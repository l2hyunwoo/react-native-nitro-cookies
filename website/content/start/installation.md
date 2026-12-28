---
description: "Install react-native-nitro-cookies and Nitro Modules, link iOS with CocoaPods, and rebuild the app."
---

# Installation

Install Nitro Cookies and Nitro Modules in an existing React Native app, then rebuild the app.

## Requirements

- `react-native-nitro-modules >=0.35.0 <1.0.0`. Check that your React Native version works with the Nitro version that you install. [Platform support](../reference/platforms#repository-configurations) lists the versions we test.
- On iOS, an app that uses CocoaPods. The iOS deployment target follows React Native.
- On Android, API 24 or later, unless your app sets a higher minimum. The device also needs a working WebView provider, such as Android System WebView, even if your app shows no WebView.

## Install the packages

::: code-group

```sh [npm]
npm install react-native-nitro-cookies react-native-nitro-modules
```

```sh [yarn]
yarn add react-native-nitro-cookies react-native-nitro-modules
```

```sh [pnpm]
pnpm add react-native-nitro-cookies react-native-nitro-modules
```

:::

## iOS

**iOS needs CocoaPods.** 1.x does not support Swift Package Manager (SPM), because `react-native-nitro-modules` 0.x has no `Package.swift`.

New React Native 0.89 apps use SPM by default. Create the app with CocoaPods instead:

```sh
npx @react-native-community/cli init MyApp --skip-spm
```

To switch an existing app from SPM to CocoaPods, run this from the app directory:

```sh
npx react-native spm deinit
```

Then install the pods from your app's `ios/` directory:

```sh
bundle exec pod install
```

If your project does not use Bundler, run `pod install` instead.

## Android

Autolinking adds the module, so you only need to rebuild and launch the app.

## Expo {#expo-projects}

Use a development build. Expo Go does not contain this module. To add the library to an app that you already have, or to create a small test app, follow [Expo development build](./expo-development-build).

## Rebuild the native app

Build and launch the app again. A native module becomes part of the app when you build it, so reloading Metro is not enough.

Then store and read [your first cookie](./first-cookie) to check that the library works. If something fails, see [troubleshooting](../guides/troubleshooting).

## Upgrade from an earlier version {#choose-the-documentation-version}

These docs cover Nitro Cookies **1.3.9**. The list methods (`getList`), the methods that delete one exact cookie (`clearCookie`), and the error codes (`CookieErrorCode`) are available from 1.3.0.

If you use 1.2.1 or earlier, upgrade and rebuild the native app. The [1.3.0 release notes](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases/tag/v1.3.0) describe the changes to request headers on iOS and tvOS, tvOS support, and WebView errors on Android.

## Coding agents {#coding-agents}

Versions after 1.3.8 contain a `check` command and a [skill](https://agentskills.io) for coding agents. The skill matches the installed version: when to use the library, common mistakes, and how to migrate. Agents do not look inside `node_modules`, so link it into your project:

```sh
npx skills sync
```

This links the skills of all your dependencies into `.agents/skills`. Review them before use. Run the command again after you add a package.

## Run the example from source

You can also try the API in the example app of the repository:

```sh
git clone https://github.com/l2hyunwoo/react-native-nitro-cookies.git
cd react-native-nitro-cookies
git checkout v1.3.9
corepack enable
yarn install --immutable
yarn nitrogen
```

Set up the native build of the example app before you run it. These commands are for working on the library itself. To use the library in your app, install it from npm as shown above.
