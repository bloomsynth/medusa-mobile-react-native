#!/usr/bin/env bash
# Re-runs the jobs of a workflow run that failed only because GitHub could not
# get them a hosted runner ("The job was not acquired by Runner of type hosted"),
# which happens during macOS runner shortages. Jobs that ran and failed are left
# alone. Stops after MAX_ATTEMPTS attempts of the run in all, and reports the jobs
# that never got a runner in the step summary and in the `no_runner_jobs` output.
#
# Needs GH_TOKEN (actions: write, checks: read), GITHUB_REPOSITORY and RUN_ID.
set -euo pipefail

: "${GITHUB_REPOSITORY:?}" "${RUN_ID:?}"
max_attempts="${MAX_ATTEMPTS:-3}"
retry_delay="${RETRY_DELAY_SECONDS:-300}"
poll_interval="${POLL_INTERVAL_SECONDS:-60}"
run_api="repos/$GITHUB_REPOSITORY/actions/runs/$RUN_ID"

summary() {
  echo "$1"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then echo "$1" >> "$GITHUB_STEP_SUMMARY"; fi
}

# Prints "<kind><TAB><job name>" for each job of the given attempt that did not
# succeed, where kind is "no-runner" (never started on a runner) or "failed".
unsuccessful_jobs() {
  gh api "$run_api/attempts/$1/jobs?per_page=100" --jq '.jobs[]
    | select(.conclusion != "success" and .conclusion != "skipped")
    | [.id, (.runner_id // 0), (.steps | length), .name] | @tsv' |
    while IFS=$'\t' read -r id runner_id steps name; do
      if gh api "repos/$GITHUB_REPOSITORY/check-runs/$id/annotations" --jq '.[].message' |
        grep -q 'was not acquired by Runner'; then
        kind=no-runner
      elif [ "$runner_id" = 0 ] && [ "$steps" = 0 ]; then
        kind=no-runner
      else
        kind=failed
      fi
      printf '%s\t%s\n' "$kind" "$name"
    done
}

while :; do
  read -r attempt status conclusion < <(
    gh api "$run_api" --jq '"\(.run_attempt) \(.status) \(.conclusion // "none")"'
  )
  if [ "$status" != completed ]; then
    sleep "$poll_interval"
    continue
  fi

  if [ "$conclusion" = success ]; then
    summary "Run $RUN_ID passed on attempt $attempt."
    exit 0
  fi
  if [ "$conclusion" != failure ]; then
    summary "Run $RUN_ID ended as $conclusion on attempt $attempt; not retrying."
    exit 0
  fi

  jobs="$(unsuccessful_jobs "$attempt")"
  printf 'Attempt %s:\n%s\n' "$attempt" "$jobs"
  if [ -z "$jobs" ] || grep -q '^failed' <<< "$jobs"; then
    summary "Run $RUN_ID failed on attempt $attempt with a real test or build failure; not retrying."
    exit 0
  fi

  no_runner="$(cut -f2 <<< "$jobs" | paste -sd, - | sed 's/,/, /g')"
  if [ "$attempt" -ge "$max_attempts" ]; then
    summary "Run $RUN_ID: no hosted runner for $no_runner after $attempt attempts. These jobs are not verified."
    echo "::warning title=Not verified: no runner::$no_runner never got a hosted runner in $attempt attempts of run $RUN_ID."
    if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "no_runner_jobs=$no_runner" >> "$GITHUB_OUTPUT"; fi
    exit 0
  fi

  echo "No hosted runner for $no_runner on attempt $attempt. Re-running in $retry_delay seconds."
  sleep "$retry_delay"
  gh api --method POST "$run_api/rerun-failed-jobs" --silent
  sleep "$poll_interval"
done
