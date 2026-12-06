# @nitro-cookies/react-native

Entries before 2.0.0 are for the 1.x package, `react-native-nitro-cookies`.

## 2.0.0-next.4

### Patch Changes

- 5afb594: iOS: keep one hidden web view on the default website data store so WebKit answers cookie store calls (such as `set`) in apps that have not created a web view yet.

## 2.0.0-next.3

### Patch Changes

- ec1203f: iOS WebKit cookie store calls now reject with `WEBKIT_TIMEOUT` when WebKit does not answer within 15 seconds, instead of leaving the promise pending forever.

## 2.0.0-next.2

### Patch Changes

- c4e6af9: Ship a README and LICENSE in `@nitro-cookies/nitro-ui`.

## 2.0.0-next.1

### Minor Changes

- 07c487f: Publish the 2.x packages under the `next` dist-tag: `@nitro-cookies/react-native` for React Native on Nitro Modules 1.0, and `@nitro-cookies/nitro-ui` for NitroUI apps. Both packages release with the same version.

## 1.3.2

### Patch Changes

- 6e1fad5: Keep the `NitroCookies` constructor in R8-minified Android release builds. Without it, apps crash at launch on Android 7.1 (API 25) with `NoSuchMethodError` when Nitro creates the HybridObject.

## 1.3.1

### Patch Changes

- 2374a53: Verify support for React Native 0.88 and rebuild the native bindings with Nitro 0.37.1. The `react-native-nitro-modules` requirement stays at `>=0.35.0 <1.0.0`. Android builds now use the host app's NDK version instead of the Android Gradle Plugin default.

For earlier releases, see [GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases).
