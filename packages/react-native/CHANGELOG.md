# @nitro-cookies/react-native

Entries before 2.0.0 are for the 1.x package, `react-native-nitro-cookies`.

## 1.3.2

### Patch Changes

- 6e1fad5: Keep the `NitroCookies` constructor in R8-minified Android release builds. Without it, apps crash at launch on Android 7.1 (API 25) with `NoSuchMethodError` when Nitro creates the HybridObject.

## 1.3.1

### Patch Changes

- 2374a53: Verify support for React Native 0.88 and rebuild the native bindings with Nitro 0.37.1. The `react-native-nitro-modules` requirement stays at `>=0.35.0 <1.0.0`. Android builds now use the host app's NDK version instead of the Android Gradle Plugin default.

For earlier releases, see [GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases).
