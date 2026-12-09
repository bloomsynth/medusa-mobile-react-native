#!/usr/bin/env bash
# Installs a pinned Maestro CLI release into ~/.maestro and adds it to the
# GitHub Actions PATH. Update MAESTRO_VERSION to upgrade.
set -euo pipefail

version="${MAESTRO_VERSION:-2.13.0}"
dir="$HOME/.maestro"
tmp="$(mktemp -d)"

curl --fail --silent --show-error --location --retry 3 \
  --output "$tmp/maestro.zip" \
  "https://github.com/mobile-dev-inc/maestro/releases/download/cli-$version/maestro.zip"
rm -rf "$dir"
mkdir -p "$dir"
unzip -q "$tmp/maestro.zip" -d "$tmp"
cp -R "$tmp/maestro/." "$dir/"
rm -rf "$tmp"

if [ -n "${GITHUB_PATH:-}" ]; then
  echo "$dir/bin" >> "$GITHUB_PATH"
fi
"$dir/bin/maestro" --version
