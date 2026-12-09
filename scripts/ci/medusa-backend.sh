#!/usr/bin/env bash
# Sets up and starts a seeded Medusa backend for the native smoke tests.
#
# Uses the Medusa version this app's SDK is pinned to (@medusajs/js-sdk in
# package.json), so a Medusa upgrade is exercised against the same backend
# version. The demo data comes from Medusa's default starter seed.
#
# Requires: DATABASE_URL pointing to a running PostgreSQL server whose user can
# create databases. Writes the store's publishable key to stdout's last line
# and to $GITHUB_OUTPUT (publishable_key) when running in GitHub Actions.
#
# Environment:
#   DATABASE_URL        postgres://user:pass@host:port/dbname (required)
#   MEDUSA_BACKEND_DIR  where to install the backend (default: $RUNNER_TEMP or /tmp)
#   MEDUSA_STARTER_REF  medusa-starter-default commit to use for config and seed
#   MEDUSA_LOG          backend log file (default: $RUNNER_TEMP/medusa.log)
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
: "${DATABASE_URL:?DATABASE_URL is required}"
backend_dir="${MEDUSA_BACKEND_DIR:-${RUNNER_TEMP:-/tmp}/medusa-backend}"
starter_ref="${MEDUSA_STARTER_REF:-9565d9d5487e470137c63824fe58c59a2098bde8}"
log_file="${MEDUSA_LOG:-${RUNNER_TEMP:-/tmp}/medusa.log}"

medusa_version="$(node --print "require('$repo_root/package.json').dependencies['@medusajs/js-sdk'].replace(/^[\\^~]/, '')")"
echo "::group::Install Medusa $medusa_version backend" >&2

if [ ! -d "$backend_dir/.git" ]; then
  git init --quiet "$backend_dir"
  git -C "$backend_dir" fetch --quiet --depth 1 https://github.com/medusajs/medusa-starter-default "$starter_ref"
  git -C "$backend_dir" checkout --quiet FETCH_HEAD
fi
cd "$backend_dir"

# The starter pins an older Medusa and uses Yarn; install the target version
# with npm instead; the starter's admin dev dependencies can lag the new
# version's peer ranges, hence --legacy-peer-deps. The admin dashboard is
# not needed for the store API.
node - "$medusa_version" <<'NODE'
const fs = require('node:fs');
const version = process.argv[2];
const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
for (const deps of [pkg.dependencies, pkg.devDependencies]) {
  for (const name of Object.keys(deps)) {
    if (name.startsWith('@medusajs/')) deps[name] = version;
  }
}
delete pkg.packageManager;
fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');
const config = fs.readFileSync('medusa-config.ts', 'utf8');
if (!config.includes('admin: { disable: true }')) {
  fs.writeFileSync(
    'medusa-config.ts',
    config.replace('defineConfig({', 'defineConfig({\n  admin: { disable: true },'),
  );
}
NODE
rm -rf yarn.lock .yarnrc.yml .yarn .npmrc

npm install --no-audit --no-fund --loglevel=error --legacy-peer-deps >&2

cat > .env <<ENV
DATABASE_URL=$DATABASE_URL
STORE_CORS=http://localhost:8081
ADMIN_CORS=http://localhost:9000
AUTH_CORS=http://localhost:8081,http://localhost:9000
JWT_SECRET=ci-only-secret
COOKIE_SECRET=ci-only-secret
ENV
echo "::endgroup::" >&2

echo "::group::Create database and seed demo data" >&2
db_name="${DATABASE_URL##*/}"
psql "${DATABASE_URL%/*}/postgres" --quiet --command "drop database if exists \"$db_name\"" >&2
psql "${DATABASE_URL%/*}/postgres" --quiet --command "create database \"$db_name\"" >&2
npx medusa db:migrate >&2
npm run seed >&2
echo "::endgroup::" >&2

echo "Starting Medusa (log: $log_file)" >&2
nohup npx medusa start > "$log_file" 2>&1 &
echo $! > "$backend_dir/medusa.pid"

for _ in $(seq 1 90); do
  if curl --silent --fail http://localhost:9000/health > /dev/null; then
    break
  fi
  sleep 2
done
if ! curl --silent --fail http://localhost:9000/health > /dev/null; then
  echo "::error::Medusa did not become healthy; last log lines follow." >&2
  tail -n 80 "$log_file" >&2
  exit 1
fi

key="$(psql "$DATABASE_URL" --no-align --tuples-only --command \
  "select token from api_key where type = 'publishable' and deleted_at is null and revoked_at is null order by created_at limit 1")"
if [ -z "$key" ]; then
  echo "::error::The seed did not create a publishable API key." >&2
  exit 1
fi

# Fail early if the store API does not return the seeded catalog.
curl --silent --fail --header "x-publishable-api-key: $key" \
  "http://localhost:9000/store/products?limit=1" | node --eval '
let body = "";
process.stdin.on("data", c => (body += c)).on("end", () => {
  const { products } = JSON.parse(body);
  if (!products?.length) { console.error("::error::Store API returned no products."); process.exit(1); }
  console.error(`Store API OK: ${products[0].title}`);
});'

echo "Medusa $medusa_version is running at http://localhost:9000" >&2
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo "publishable_key=$key" >> "$GITHUB_OUTPUT"
fi
echo "$key"
