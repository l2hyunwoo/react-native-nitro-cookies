# 2.x prerelease

Nitro Cookies 2.x runs on Nitro 1.0 alpha builds and adds a package for NitroUI apps.
It is a prerelease and is published under the `next` npm dist-tag. The other pages on this site describe 1.3.0.

## Packages and versions

| Package                                  | Host                            | Nitro runtime                                                                         | Minimum platforms               |
| ---------------------------------------- | ------------------------------- | ------------------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 or later      | `react-native-nitro-modules` and `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.3.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                                  | iOS 16, Android API 26          |
| `react-native-nitro-cookies` (1.x)       | React Native                    | `react-native-nitro-modules` `>=0.35.0 <1.0.0`                                        | iOS, tvOS, Android API 24       |

Use the exact Nitro version in the table. Other Nitro alpha builds are not tested.
Both 2.x packages release with the same version number and expose the same API as 1.3.0.

## Relationship to 1.x

The 1.x package, `react-native-nitro-cookies`, stays the stable release and keeps the `latest` dist-tag.
2.x uses new package names, so installing it does not replace 1.x by accident.
Stay on 1.x if your app uses `react-native-nitro-modules` 0.x or CocoaPods.

## Install in a React Native app

```sh
npm install @nitro-cookies/react-native@next react-native-nitro-modules@1.0.0-alpha.nightly.137.gd4793c40b8b8 nitro-core@1.0.0-alpha.nightly.137.gd4793c40b8b8
```

The iOS module builds through Swift Package Manager, not CocoaPods. It needs iOS 16 or later.
From your app directory, link the Swift packages, then rebuild the native app:

```sh
npx react-native spm
```

To move from 1.x, replace the package and the Nitro runtime, change imports from `react-native-nitro-cookies` to `@nitro-cookies/react-native`, set the iOS deployment target to 16.0 or later, and rebuild both native apps.

## Install in a NitroUI app

```sh
bun add @nitro-cookies/nitro-ui@next
```

`nitro-ui prepare` links the module because its `nitro.json` declares the `bare` environment. `bun install`, `bun run ios`, and `bun run android` run that step. Rebuild the native app after you add the package.

```ts
import NitroCookies from "@nitro-cookies/nitro-ui";
```

## Android first-call latency

On Android, the first cookie call in a process initializes `CookieManager` and the WebView provider. In release builds, the first `getListSync()` took 104 ms in a React Native app and 21 ms in a NitroUI app. On iOS, the slowest synchronous call in a NitroUI app was 2.3 ms.
Do not make the first cookie call during an animation or another time-critical frame.
