# Development

## Install and verify

Use Node 24 from `.nvmrc` (with nvm: `nvm install && nvm use`) and the npm version
recorded in `package.json#packageManager`. Other supported Node versions are
listed in `package.json#engines`.

```sh
npm install --global npm@11.19.1
npm ci
# Only for a new checkout; preserve an existing .env.
cp .env.template .env
npm run verify
```

`verify` runs ESLint, TypeScript without emitting files, and Jest serially with
Watchman disabled. Unit tests mock backend calls and native modules; a backend,
Android SDK, Xcode, and real API key are not required. CI uses the same command
on pull requests and pushes to `main`, with a copy of the environment template.

Use `npm run test:ci -- --runTestsByPath __tests__/checkout-shipping.test.tsx`
for a focused test while developing. Use `npm install` when intentionally
changing dependencies, and include `package-lock.json` with the change.

## Connect a Medusa backend

The backend is managed separately. See the [Medusa installation guide](https://docs.medusajs.com/learn/installation)
for PostgreSQL, database configuration, and installation. Choose to skip the
optional web storefront; this repository provides the mobile storefront. Use the
version tested in the README when reproducing compatibility checks.

For an existing checkout of `medusa-starter-default`, run these commands in its
backend package directory using its configured package manager (the local backend
uses pnpm):

```sh
pnpm install --frozen-lockfile
pnpm exec medusa db:migrate
# Once on a fresh development database to populate demo data:
pnpm run seed
pnpm run dev
```

The starter seed populates products, inventory, regions, shipping options, the
manual payment provider, and a publishable API key linked to a sales channel.
Treat it as initialization for a fresh demo database; do not reseed an existing
store as a troubleshooting step. In Admin (`http://localhost:9000/app`), obtain a
publishable API key and ensure it is associated with the channel containing your
products. Use that key for `PUBLISHABLE_API_KEY`; admin credentials and secret
keys do not belong in the mobile app.

If the backend retains the starter Git history and has `UPSTREAM.md`, follow
that document to merge starter changes and apply backend upgrades. The mobile
repository does not perform those merges or database migrations.

## Environment values

`.env.template` is the canonical template. `.env` is ignored by Git. Values are
compiled into the app by `react-native-dotenv`; restart Metro with a cleared
cache and reload the app after changing them.

| Variable                 | Purpose                                                 |
| ------------------------ | ------------------------------------------------------- |
| `MEDUSA_BACKEND_URL`     | Medusa server base URL reachable from the device        |
| `PUBLISHABLE_API_KEY`    | Store API key associated with the product sales channel |
| `DEFAULT_LOCALE`         | `en-US` or `id-ID`; default is `en-US`                  |
| `STRIPE_PUBLISHABLE_KEY` | Stripe publishable key; empty disables card payment     |

| Target                  | Local backend URL                                               |
| ----------------------- | --------------------------------------------------------------- |
| Android Studio emulator | `http://10.0.2.2:9000` (template default)                       |
| iOS simulator           | `http://localhost:9000`                                         |
| Physical device         | Host computer's LAN IP, for example `http://192.168.1.100:9000` |

A saved locale overrides `DEFAULT_LOCALE`. Region, cart, and authentication also
persist in AsyncStorage; use the app's settings/logout controls where possible
when diagnosing stale state.

## Stripe payments

Checkout pays with Stripe through the Payment Sheet from
`@stripe/stripe-react-native`. The backend must register Medusa's Stripe
provider (`@medusajs/medusa/payment-stripe`, id `stripe`) with the secret key,
and the region must enable `pp_stripe_stripe`. Only the publishable key goes in
this app's `.env`; the secret key stays in the backend.

Use test-mode keys (`pk_test_…` and `sk_test_…`) and Stripe's
[test cards](https://docs.stripe.com/testing). The Stripe account's country
limits which cards work: an Indian account registered as an individual accepts
only domestic INR payments, so test with an INR region and Stripe's India card
`4000 0035 6000 0008`.

Cards that need 3D Secure complete in the sheet, but Medusa relies on Stripe
webhooks to update payments confirmed later. For local testing, forward them
with the Stripe CLI and set the printed `whsec_…` value as the backend's
webhook secret:

```sh
stripe listen --forward-to localhost:9000/hooks/payment/stripe_stripe
```

## Run Android

Install the Android development tools described in the
[React Native environment guide](https://reactnative.dev/docs/set-up-your-environment).
Use JDK 17. SDK, build tools, and NDK versions are declared in
`android/build.gradle`; install those versions through Android Studio. Configure
`ANDROID_HOME` and SDK tools on `PATH`, or an ignored `android/local.properties`.

Start the backend and an Android emulator, then start Metro in one terminal:

```sh
npm start -- --reset-cache
```

In another terminal at this repository root:

```sh
adb devices
npm run android
```

If the installed app cannot reach Metro over USB, use `adb reverse tcp:8081 tcp:8081`.
That forwards Metro only; the backend URL must still be reachable from the device.

## Run iOS

A full Xcode installation and a simulator are required. Install the Ruby gems
from the Gemfile and then CocoaPods dependencies:

```sh
bundle install
cd ios
bundle exec pod install
cd ..
npm run ios
```

The Podfile links pods as dynamic frameworks. `@stripe/stripe-react-native`
resolves the Stripe iOS SDK through Swift Package Manager, which React Native
supports only with dynamic frameworks, so with static linkage `pod install`
fails with a `[stripe-react-native]` error. Leave `USE_FRAMEWORKS` unset or set
it to `dynamic`. After a dependency change, commit the `ios/Podfile.lock` and
`ios/RnStarterMedusa.xcodeproj` changes that `pod install` makes.

After a React Native upgrade, delete `ios/Pods` before `pod install`. CocoaPods
keeps its cached copy of the `React-Core-prebuilt` podspec, so an existing
`ios/Pods` keeps the previous version's prebuilt React Native core, and the
build fails with missing `React/...` headers.

## Native smoke test

The `Native smoke test` workflow (`.github/workflows/native-smoke.yml`) takes 20
to 45 minutes, so it runs only on demand: on `main` before each GitHub release,
and on a branch that changes native code, such as a React Native upgrade. Start it
from the Actions tab or with `gh workflow run native-smoke.yml --ref <branch>`. For each
platform it starts a Medusa backend with the starter's demo seed, at the version
`@medusajs/js-sdk` is pinned to (`scripts/ci/medusa-backend.sh`), builds a release
app pointed at it, and runs the [Maestro](https://maestro.dev) flows in
`e2e/maestro` on an Android emulator and an iOS simulator. The flow checks that
the app starts, the catalog and categories load, the main tabs render, search
finds a product, and a variant can be added to the cart.

Screenshots, Maestro debug output, and the backend log are uploaded as workflow
artifacts. CI caches Gradle outputs, the emulator snapshot, CocoaPods, Xcode
compilation outputs, and the backend's dependencies. Caches saved by runs on
`main` are restored by runs on other branches; the Gradle cache is saved only from
`main`. If `pod install` changes `ios/Podfile.lock` or the Xcode project,
the iOS job adds a warning, prints the patch in its log, and uploads the changes
as the `ios-pod-install-changes` artifact; commit them with the dependency change.

The iOS job needs a hosted macOS runner, and during runner shortages GitHub can
give up before the job starts ("The job was not acquired by Runner of type
hosted"). The `Native smoke test retry` workflow
(`.github/workflows/native-smoke-retry.yml`) watches for that: when a run fails
only because jobs got no runner, it re-runs them up to 3 attempts in all. A job
that ran and failed is never re-run. If a job still gets no runner, the retry
run's summary lists it as not verified; a release can then go out with that
platform marked as not verified, but never with a failed job.

To run the flow locally, start a seeded backend, put its URL and publishable key
in `.env`, install a release build on an emulator or simulator, then run
`maestro test -e APP_ID=<id> e2e/maestro` with the Android `applicationId` or the
iOS bundle identifier. Release Android
builds allow `http://` backends only when built with
`-PallowCleartextTraffic=true`. Flows select elements by visible English copy;
update them when that copy changes.

## Releases

Releases are GitHub releases tagged `v<version>`, where the version is the one in
the root `package.json`. The `Release` workflow (`.github/workflows/release.yml`)
checks the tag against `package.json` and publishes the release, marked as latest
(a tag with a hyphen, such as `v1.3.0-rc.1`, becomes a prerelease). Its notes
start with the notes you give, or an annotated tag's message after its first
line, and GitHub's generated notes follow.

Either push the tag, or run the workflow from the Actions tab and let it create
the tag:

```sh
gh workflow run release.yml -f tag=v1.3.0 -f target=<commit SHA> -f notes="$(cat notes.md)"
```

A tag push runs the workflow file at the tagged commit, so for a tag whose commit
predates the workflow, run it by hand instead. `create-medusa-mobile@<version>`
tags are separate: they publish the CLI to npm.

## Watchman troubleshooting

Jest does not use Watchman in `test:ci`. If Metro fails because the host's Watchman
installation cannot load a shared library, check `watchman --version`. A temporary
Metro config can bypass Watchman while preserving the repository configuration.
From the repository root:

```sh
node <<'NODE'
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const root = process.cwd();
const file = path.join(os.tmpdir(), 'medusa-mobile-metro-no-watchman.cjs');
fs.writeFileSync(file, `
const config = require(${JSON.stringify(path.join(root, 'metro.config.js'))});
module.exports = {
  ...config,
  projectRoot: ${JSON.stringify(root)},
  resolver: {...config.resolver, useWatchman: false},
};
`);
console.log(file);
NODE
```

Pass the printed path to `npm start -- --config <printed-path> --reset-cache`.
Do not commit the temporary config or machine-specific library paths.

## Manual validation

Choose checks that match the change. Record which platform and backend version
you exercised, and which checks remain unverified.

- Catalog: load products and region-specific prices, select a variant, and confirm
  stocked variants can be added while unavailable variants are blocked.
- Search: open search from Home, type a term, and confirm results update after
  typing pauses, use region prices, paginate, and show the empty state for no match.
- Related products: open a product in a collection and confirm "You May Also Like"
  lists other products from it (not the current one) with region prices; check a
  category-only product, and that the section is hidden when nothing else matches.
- Cart controls: tap the center and padding of View Cart after the reveal, repeat
  after adding/removing items, and check width, opacity, and badge animations.
- Cart data: add, update, and remove items; confirm totals and persisted state.
- Checkout: submit a valid address; confirm payment cannot be reached without a
  saved shipping method or while a shipping update is in flight; select manual
  payment, confirm the summary, and complete an order on a development backend.
- Stripe: in a Stripe-enabled region, select Stripe and pay with a test card;
  confirm the order opens and the payment appears in the Stripe Dashboard. Close
  the sheet once to confirm checkout stays on review, and try a declined card.
- Authentication and region changes: confirm the cart follows the customer and
  selected region when touching those flows.

A successful manual-payment checkout does not validate Stripe. Jest covers
shipping guards, payment summary selection, and the Stripe helper's handling of
sessions and Payment Sheet results with the native SDK mocked; native gestures,
live inventory, the real Payment Sheet, and full order completion require the
relevant manual checks above.
