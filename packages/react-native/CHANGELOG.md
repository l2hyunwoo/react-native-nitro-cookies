# @nitro-cookies/react-native

Entries before 2.0.0 are for the 1.x package, `react-native-nitro-cookies`.

## 2.0.0-next.6

### Patch Changes

- fe322aa: Check the cookie domain against the URL host more strictly when cookies are written and read, and ignore case in the comparison. Some cookies that were stored or returned before can now be rejected or skipped. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/next/reference/writing).
- 02d73da: Check the name, value, path, and domain of a cookie more strictly before storing it. Some values that were stored before can now be rejected. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/next/reference/writing) for the accepted input.
- 261fa76: Simplify the shared error handling in the JavaScript wrapper. Behavior and the public API are unchanged.

## 2.0.0-next.5

### Patch Changes

- 7d29f59: Update the 2.x packages for React Native 0.89 and NitroUI 0.8. `@nitro-cookies/react-native` now requires `react-native-nitro-modules` and `nitro-core` `1.0.0-nightly.145.g8bde43445887`. `@nitro-cookies/nitro-ui` stays on Nitro `1.0.0-alpha.nightly.137.gd4793c40b8b8`, the version that NitroUI 0.8 pins. On Android, React Native 0.89 apps need one temporary Gradle setting, which the README describes.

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
