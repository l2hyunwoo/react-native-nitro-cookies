# react-native-nitro-cookies

## 1.3.8

### Patch Changes

- b482224: Check the cookie domain against the URL host more strictly when cookies are written and read, and ignore case in the comparison. Some cookies that were stored or returned before can now be rejected or skipped. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/writing).
- abf0ce0: Check the name, value, path, and domain of a cookie more strictly before storing it. Some values that were stored before can now be rejected. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/writing) for the accepted input.
- 4714332: The device tests in this repository now use only the simulator or device that you name. The package code did not change.
- a933dc8: Simplify the shared error handling in the JavaScript wrapper. Behavior and the public API are unchanged.

## 1.3.7

### Patch Changes

- 9ba7716: Shorten the README and link to the documentation site for the iOS setup.

## 1.3.6

### Patch Changes

- e4c2deb: Rebuild the native bindings with Nitro 0.37.2 and verify support for React Native 0.89 with CocoaPods. The `react-native-nitro-modules` requirement stays at `>=0.35.0 <1.0.0`. Swift Package Manager is not supported, because `react-native-nitro-modules` 0.x has no `Package.swift`.

## 1.3.5

### Patch Changes

- 9278abb: iOS: keep one hidden web view on the default website data store so WebKit answers cookie store calls (such as `set`) in apps that have not created a web view yet.

## 1.3.4

### Patch Changes

- f7e0144: iOS WebKit cookie store calls now reject with `WEBKIT_TIMEOUT` when WebKit does not answer within 15 seconds, instead of leaving the promise pending forever.

## 1.3.3

### Patch Changes

- d54766d: Add a React Native smoke script that calls every public API on iOS and Android, and a script that compares the public API against a base ref.
- 08fced9: Android: limit library codegen to `src/` so release builds no longer fail in dex merging with duplicate `com.facebook.fbreact.specs.*` classes, and make `getAllList()` reject with its own method name in the `PLATFORM_UNSUPPORTED` message.

## 1.3.2

### Patch Changes

- 6e1fad5: Keep the `NitroCookies` constructor in R8-minified Android release builds. Without it, apps crash at launch on Android 7.1 (API 25) with `NoSuchMethodError` when Nitro creates the HybridObject.

## 1.3.1

### Patch Changes

- 2374a53: Verify support for React Native 0.88 and rebuild the native bindings with Nitro 0.37.1. The `react-native-nitro-modules` requirement stays at `>=0.35.0 <1.0.0`. Android builds now use the host app's NDK version instead of the Android Gradle Plugin default.

For earlier releases, see [GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases).
