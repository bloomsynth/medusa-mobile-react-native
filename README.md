<div align="center">

# Medusa Mobile

**The open-source React Native storefront for Medusa v2.**<br />
Browsing, search, cart, checkout, accounts, and themes are ready on day one, so you can ship your store's iOS and Android app faster.

Made by [BloomSynth](https://bloomsynth.com/medusa-mobile/).

[![GitHub stars](https://img.shields.io/github/stars/bloomsynth/medusa-mobile-react-native?style=flat&logo=github)](https://github.com/bloomsynth/medusa-mobile-react-native/stargazers)
[![Verify](https://github.com/bloomsynth/medusa-mobile-react-native/actions/workflows/verify.yml/badge.svg)](https://github.com/bloomsynth/medusa-mobile-react-native/actions/workflows/verify.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Tested with Medusa 2.25.5](https://img.shields.io/badge/Medusa-tested%20with%202.25.5-blue)](https://github.com/medusajs/medusa/releases/tag/v2.25.5)
[![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20Android-lightgrey)](#-getting-started-with-react-native-medusa)
[![TypeScript](https://img.shields.io/badge/TypeScript-strict-3178c6?logo=typescript&logoColor=white)](tsconfig.json)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen)](CONTRIBUTING.md)

[Quick start](#-quick-start) · [Features](#-features) · [Themes](#-themes) · [Roadmap](#-roadmap) · [Flutter version](#-flutter-version) · [Contributing](CONTRIBUTING.md)

Building with Flutter? See [Medusa Mobile for Flutter](https://github.com/bloomsynth/medusa-mobile-flutter).

⭐ **If Medusa Mobile saves you time, please star the repo.** It helps other Medusa developers find it.

<!--
  Demo GIF slot: record browse → search → add to cart → checkout → theme switch
  (about 10–15 s, ~360 px wide), save it as docs/media/demo.gif, and replace the
  image below with:
  <img src="docs/media/demo.gif" alt="Medusa Mobile demo" width="360" />
-->
<img src="https://i.imgur.com/LKvNyGX.png" alt="Medusa Mobile screens" />

</div>

## 💡 Why Medusa Mobile?

- **One command to start.** `npx create-medusa-mobile my-store` creates your store's app with its own name, bundle ID, and backend settings.
- **Complete shopping flow.** Product listing, search, cart, promo codes, guest checkout, accounts, and order history all work against a real Medusa v2 backend.
- **Pinned to Medusa.** Tested with the Medusa **2.25.5** starter backend using the official JS SDK.
- **Easy to brand.** It ships with several themes and dark mode, built on NativeWind (Tailwind) tokens you can replace.
- **Ready for real stores.** It supports multiple regions, Fluent localization, strict TypeScript, CI, and unit tests.
- **Plain React Native CLI.** There are no proprietary services, it is MIT licensed, and you can [add Expo](#-expo-usage) if you prefer it.

## ⚡ Quick start

You need a running [Medusa v2 backend](https://docs.medusajs.com/learn/installation) and a [React Native environment](https://reactnative.dev/docs/set-up-your-environment).

```bash
npx create-medusa-mobile my-store
cd my-store
npm start   # in another terminal: npm run android or npm run ios
```

The CLI asks for your app name, bundle ID, backend URL, and publishable key. It
then renames the Android and iOS projects, writes `.env`, installs dependencies,
and makes the first Git commit. For iOS pods, emulator networking, and
troubleshooting, see [full setup](#-getting-started-with-react-native-medusa).

## ✨ Features

- 🛍️ Product browsing with infinite scroll
- 🔎 Product search
- 👤 User authentication and profile management
- 🔍 Categories and collections
- 🛒 Cart management
- 🏃‍♂️ Guest checkout
- 📦 Order tracking
- 🎨 Beautiful UI with smooth animations
- 🌍 Multi-region support
- 🌐 Localization support
- 🌙 Dark/Light theme support
- 🎭 Multiple themes built-in
- 📱 Native performance with Reanimated

## 🎨 Themes
![Multiple themes](https://i.imgur.com/CfogW5z.png)

Fully customizable using the existing themes or create your own.

## 🛠️ Tech Stack

- React Native
- TypeScript
- Medusa JS
- React Query
- React Navigation
- NativeWind (TailwindCSS)
- React Native Reanimated

## 📋 Prerequisites

Before you begin, ensure you have:
- Node.js 22.22+ (22.x), 24.3+ (24.x), or 26+, and Git
- React Native development environment - [Set Up Your Environment](https://reactnative.dev/docs/set-up-your-environment)
- A running Medusa v2 backend server - [Medusa v2 installation](https://docs.medusajs.com/learn/installation)

## 🚀 Getting Started with React Native Medusa

### Step 1: Create your project

```bash
npx create-medusa-mobile my-store
cd my-store
```

The CLI prompts for the app name, display name, bundle ID, Medusa backend URL,
and publishable API key. It copies this template, renames the Android and iOS
projects, writes `.env`, runs `npm ci`, and makes an initial Git commit. Pass
`--yes` and options such as `--bundle-id` to skip the prompts; see the
[CLI guide](packages/create-medusa-mobile/README.md) for every option.

For the backend URL, use `http://10.0.2.2:9000` for the Android Studio emulator
(the default), `http://localhost:9000` for the iOS simulator, or your computer’s
LAN IP for a physical device. The publishable key must be linked to the sales
channel containing your products. You can change both later in `.env`. See the
[development guide](docs/development.md) for backend setup and troubleshooting.

To work on Medusa Mobile itself, for example to
[contribute](CONTRIBUTING.md), clone the repository instead:

```bash
git clone git@github.com:bloomsynth/medusa-mobile-react-native.git medusa-mobile
cd medusa-mobile
npm ci
cp .env.template .env
```

### Step 2: Start Metro Server

```bash
npm start
```

### Step 3: Run the Application

For Android:
```bash
npm run android
```

For iOS:
Install dependencies for iOS:
```bash
bundle install
cd ios
bundle exec pod install
cd ..
```

Run the application:
```bash
npm run ios
```

## 📱 Expo Usage

This project uses React Native CLI to ensure maximum flexibility for all developers. However, Expo users are more than welcome! You can easily add Expo support with a single command.

[Learn more about migrating to Expo CLI](https://docs.expo.dev/bare/using-expo-cli/)

## 🐦 Flutter version

[Medusa Mobile for Flutter](https://github.com/bloomsynth/medusa-mobile-flutter) is a port of this app to Flutter, with the same screens and design: browsing, search, cart, checkout with manual payment and Stripe, accounts, regions, and themes. Use it if your team works in Dart. The [Medusa Mobile site](https://bloomsynth.com/medusa-mobile/) covers both apps.

## 📁 Project Structure

```
app/
├── screens/       # Screen components
├── components/    # Reusable UI components
├── data/          # Data context providers
├── styles/        # Theme and style utilities
├── utils/         # Helper functions
└── api/           # API client configuration
```

## Development and AI agents

Start with [AGENTS.md](AGENTS.md) for repository instructions, the
[development guide](docs/development.md) for setup and validation, the
[architecture guide](docs/architecture.md) for state flow and dependency constraints,
and [App hooks](docs/app-hooks.md) for the shared state and theme APIs.
Use Node from `.nvmrc` and the npm version recorded in `package.json`.

```sh
npm run verify
```

This runs lint, TypeScript, and unit tests. GitHub Actions runs the same checks on
pull requests and pushes to `main`. Native builds and live backend checks are
covered separately in the development guide.

## 📍 Roadmap

Here are the planned features and improvements:

- [x] 🎁 Promo code support
- [x] 🌍 Region selector for multi-region support
- [x] 📖 Developer Guide
- [x] 🌐 Localization support
- [x] 🔄 Related products suggestions
- [x] 🔍 Product search functionality
- [x] 💳 Stripe integration for secure payments
- [x] 📦 cli-tool to generate a new project from this template
- [ ] 🎨 Advanced customization options
- [ ] 🔌 Plugins to extend the functionality of the app

## 📖 Developer Guide

See [App hooks](docs/app-hooks.md) for the cart, region, customer, checkout, and
theme hooks, with usage examples.

## 🛡️ License

This project is licensed under the MIT License.

---

<div align="center">

If you use Medusa Mobile, [⭐ star it on GitHub](https://github.com/bloomsynth/medusa-mobile-react-native/stargazers) and [share what you built](https://github.com/bloomsynth/medusa-mobile-react-native/discussions).

</div>

