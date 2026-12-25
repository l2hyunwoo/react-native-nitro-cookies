# 2.x prerelease

Nitro Cookies 2.x runs on Nitro 1.0 alpha builds and adds a package for NitroUI apps.
It is a prerelease and is published under the `next` npm dist-tag. The other pages on this site describe 1.3.0.

## Packages and versions

| Package                                  | Host                            | Nitro runtime                                                                   | Minimum platforms               |
| ---------------------------------------- | ------------------------------- | ------------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 or later      | `react-native-nitro-modules` and `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                            | iOS 16, Android API 26          |
| `react-native-nitro-cookies` (1.x)       | React Native                    | `react-native-nitro-modules` `>=0.35.0 <1.0.0`                                  | iOS, tvOS, Android API 24       |

Use the exact Nitro version in the table. Other Nitro alpha builds are not tested.
The two packages use different Nitro versions because each NitroUI release pins one.

### Tested versions

| Package        | Host                | iOS                                  | Android                                                    |
| -------------- | ------------------- | ------------------------------------ | ---------------------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: works. CocoaPods: not supported | Works with [one extra step](#react-native-0-89-on-android) |
| `react-native` | React Native 0.88.2 | SPM: works. CocoaPods: not supported | Works                                                      |
| `nitro-ui`     | NitroUI 0.8.0       | Works                                | Works                                                      |

On tvOS, the package was tested on a simulator with react-native-tvos 0.89.0-0. `npx react-native spm` in that version cannot download its prebuilt tvOS files, because it looks in the iOS Maven group. The test passed them through `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH` and `RN_DEPS_TARBALL_PATH`. The SPM setup also reads only `IPHONEOS_DEPLOYMENT_TARGET`, so set it to 16.0 together with `TVOS_DEPLOYMENT_TARGET`.

Both 2.x packages release with the same version number and expose the same API as 1.3.0.

## Relationship to 1.x

The 1.x package, `react-native-nitro-cookies`, stays the stable release and keeps the `latest` dist-tag.
2.x uses new package names, so installing it does not replace 1.x by accident.
Stay on 1.x if your app uses `react-native-nitro-modules` 0.x or CocoaPods.

## Install in a React Native app

```sh
npm install @nitro-cookies/react-native@next react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 nitro-core@1.0.0-nightly.145.g8bde43445887
```

The iOS module builds through Swift Package Manager (SPM), not CocoaPods. It needs iOS 16 or later, and every native dependency of the app needs a `Package.swift`.

1. Set the app's iOS deployment target to 16.0 or later. Do this first, because the SPM setup copies the target.
2. From your app directory, link the Swift packages:

```sh
# The app uses CocoaPods:
npx react-native spm add --deintegrate
# The app already uses SPM (the default for new React Native 0.89 apps):
npx react-native spm update
```

Then rebuild the native app.

To move from 1.x, replace the package and the Nitro runtime, change imports from `react-native-nitro-cookies` to `@nitro-cookies/react-native`, set the iOS deployment target to 16.0 or later, and rebuild both native apps.

### React Native 0.89 on Android

This temporary step is only for 2.x prereleases on Android with React Native 0.89. The current Nitro v1 nightlies do not set the C++ flags that React Native 0.89 needs, so `react-native-nitro-modules` fails to build with `'folly/folly-config.h' file not found`. Add this to the end of your app's `android/build.gradle`:

```groovy
// Remove this block when a react-native-nitro-modules release sets these flags itself.
subprojects { subproject ->
    if (subproject.name == "react-native-nitro-modules") {
        subproject.plugins.withId("com.android.library") {
            subproject.android.defaultConfig.externalNativeBuild.cmake.cppFlags(
                "-DRN_SERIALIZABLE_STATE",
                "-DFOLLY_NO_CONFIG=1",
                "-DFOLLY_HAVE_CLOCK_GETTIME=1",
                "-DFOLLY_USE_LIBCPP=1",
                "-DFOLLY_CFG_NO_COROUTINES=1",
                "-DFOLLY_MOBILE=1",
                "-DFOLLY_HAVE_RECVMMSG=1",
                "-DFOLLY_HAVE_PTHREAD=1",
                "-DFOLLY_HAVE_XSI_STRERROR_R=1"
            )
        }
    }
}
```

To avoid this step, use React Native 0.88 (tested with 0.88.2). iOS and 1.x do not need it. This step has not been tested with Expo.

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
