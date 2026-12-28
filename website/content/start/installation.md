# Installation

Nitro Cookies 2.x is a prerelease that runs on Nitro 1.0 alpha builds. Install it with the npm `next` tag. React Native apps and NitroUI apps use different packages.

## Packages and versions

| Package                                  | Host                            | Nitro version                                                                   | Minimum platforms               |
| ---------------------------------------- | ------------------------------- | ------------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 or later      | `react-native-nitro-modules` and `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                            | iOS 16, Android API 26          |

Use the exact Nitro version in the table. We have not tested other Nitro alpha builds.
The two packages use different Nitro versions because each NitroUI release needs one specific version. Both packages are always released with the same version number.

On Android, the device also needs a working WebView provider, such as Android System WebView, even if your app shows no WebView.

If your app uses CocoaPods and cannot change, or uses `react-native-nitro-modules` 0.x, stay on 1.x.

## Install in a React Native app

```sh
npm install @nitro-cookies/react-native@next \
  react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 \
  nitro-core@1.0.0-nightly.145.g8bde43445887
```

### iOS

The iOS module builds through Swift Package Manager (SPM), not CocoaPods. Every native dependency of your app needs a `Package.swift`.

1. Set the iOS deployment target of your app to 16.0 or later. Do this first, because the SPM setup copies the value.
2. From your app directory, link the Swift packages:

```sh
# The app uses CocoaPods:
npx react-native spm add --deintegrate
# The app already uses SPM (the default for new React Native 0.89 apps):
npx react-native spm update
```

### Android

With React Native 0.88, autolinking adds the module and you do not need to change anything. With React Native 0.89, follow the next step.

### React Native 0.89 on Android

This step is temporary. You need it only for 2.x prereleases on Android with React Native 0.89. The current Nitro v1 nightlies do not set the C++ flags that React Native 0.89 needs, so `react-native-nitro-modules` fails to build with `'folly/folly-config.h' file not found`. Add this to the end of your app's `android/build.gradle`:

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

To avoid this step, use React Native 0.88 (tested with 0.88.2). iOS and 1.x do not need it.

### Expo {#expo}

We have not tested 2.x with Expo. It does not work in Expo Go, which does not contain this native module.

### Rebuild and check

Build and launch the native app again. A native module becomes part of the app when you build it, so reloading Metro is not enough.

Then store and read [your first cookie](./first-cookie) to check that the library works. If something fails, see [troubleshooting](../guides/troubleshooting).

## Install in a NitroUI app

```sh
bun add @nitro-cookies/nitro-ui@next
```

`nitro-ui prepare` links the module. `bun install`, `bun run ios`, and `bun run android` run it for you. Rebuild the native app after you add the package.

```ts
import NitroCookies from "@nitro-cookies/nitro-ui";
```

The examples in these docs import `@nitro-cookies/react-native`. In a NitroUI app, change only the import.

## Upgrade from 1.x

The 1.x package, `react-native-nitro-cookies`, is still the stable release. Stay on 1.x if your app uses `react-native-nitro-modules` 0.x or CocoaPods.

1. Replace `react-native-nitro-cookies` with `@nitro-cookies/react-native`, and install the Nitro versions above.
2. Change imports from `react-native-nitro-cookies` to `@nitro-cookies/react-native`. The methods and types are the same as in 1.3.8.
3. Set the iOS deployment target to 16.0 or later, follow the iOS and Android steps above, and rebuild both native apps.

## Tested versions

| Package        | Host                | iOS                                  | Android                                                    |
| -------------- | ------------------- | ------------------------------------ | ---------------------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: works. CocoaPods: not supported | Works with [one extra step](#react-native-0-89-on-android) |
| `react-native` | React Native 0.88.2 | SPM: works. CocoaPods: not supported | Works                                                      |
| `nitro-ui`     | NitroUI 0.8.0       | Works                                | Works                                                      |

### tvOS

We tested tvOS on a simulator with react-native-tvos 0.89.0-0. In that version, `npx react-native spm` cannot download the prebuilt tvOS files, because it looks for them in the iOS Maven group. For the test, we set `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH`, and `RN_DEPS_TARBALL_PATH` to the paths of the files.
The SPM setup reads only `IPHONEOS_DEPLOYMENT_TARGET`, so set both it and `TVOS_DEPLOYMENT_TARGET` to 16.0.

## Android first-call latency

On Android, the first cookie call after your app starts is slow, because it starts `CookieManager` and the WebView provider. In release builds, the first `getListSync()` took 104 ms in a React Native app and 21 ms in a NitroUI app. On iOS, the slowest synchronous call in a NitroUI app took 2.3 ms.
Do not make the first call during an animation or at another moment when a delay is visible.
