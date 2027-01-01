# @nitro-cookies/react-native

Entries before 2.0.0 are for the 1.x package, `react-native-nitro-cookies`.

## 2.0.0-next.9

### Patch Changes

- 7a3c2db: Say in the npm description what the package does, and remove the `high-performance` keyword.

## 2.0.0-next.8

### Minor Changes

- 48e995b: `clearByName` and `clearByNameSync` now remove every cookie with the name that `get` returns for the URL. Earlier versions removed only one cookie, or none on Android when its path or domain differed, and could still return `true`. This can remove a parent-domain cookie that other subdomains share. To remove only one cookie, use `clearCookie`. On Android, the call fails with `STORAGE_ERROR` if a cookie is still stored.
- f5a54e3: Android async writes and deletions now save the change to disk before the Promise resolves. Earlier versions could lose a login or bring back a deleted cookie if the app process ended within about 30 seconds. Each call now waits for the disk, so write many cookies with `setMany`. Sync methods do not wait: call `flush()` after them.
- f76ea92: Android async writes (`set`, `setMany`, `setFromResponse`) now wait for CookieManager and resolve to `false` when it rejects a cookie. Earlier versions always resolved to `true`. Check the result where your app depends on the cookie. `set` can now store `__Host-` cookies: use an HTTPS URL, `secure: true` and path `/`, and omit `domain`.
- c8811c6: `setFromResponse` and `setFromResponseSync` now store one cookie per line on iOS and tvOS, as on Android. They return `false` when a cookie in the value is not stored. Earlier versions returned `true`. On Android, only `setFromResponse` reports cookies that CookieManager rejects. Nothing is stored if a line has no `name=` before the first `;`, or if a later line starts with a cookie attribute such as `Max-Age=`. Check the result where your app depends on the cookies.

### Patch Changes

- 21ed04b: The Apple test script in this repository no longer collects simulator diagnostics after a run, and it can build and test in separate steps. The package code did not change.
- 4ac6055: Limit the Android write-result and flush warnings in `nitro-cookies check` to synchronous calls. Update the coding agent skill to explain partial response writes and deletion by name.

## 2.0.0-next.7

### Minor Changes

- 316492d: Add `npx -p @nitro-cookies/react-native nitro-cookies check`, which lists the calls to change when an app moves from `@react-native-cookies/cookies`, and a skill for coding agents.
- 1629832: Reject an invalid `expires` with `PARSE_ERROR`. Earlier versions usually ignored it and stored a session cookie. ISO 8601 values without fractional seconds, such as `2030-01-01T00:00:00Z`, now work. To store a session cookie, omit `expires`.

### Patch Changes

- df52049: Simplify the Android implementation. Behavior and the public API are unchanged.
- b517668: The device tests in this repository now use only the simulator or device that you name. The package code did not change.
- 8da7ff2: Remove the contributor guides (`AGENTS.md`) from the npm package.
- 8da7ff2: iOS and tvOS: a cookie written with `httpOnly: true` and no `domain` is now stored for the URL host only, like a cookie without `httpOnly`. Set `domain` with a leading dot, such as `.example.com`, if subdomains need the cookie. The new cookie replaces the one that an earlier version stored for the same call. If you delete such a cookie with `clearCookie`, omit `domain` or use the value from `getList`. To cover users who have not written the cookie again since the update, delete both: once with the dotted host and once without `domain`. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/writing).

  `await` a write before you delete the cookie. Otherwise, the deletion can finish first and the cookie stays. With the iOS WebKit store, this happens more often the first time the app writes a cookie again that an earlier version stored.

  To delete an `httpOnly` cookie, use `clearCookie` or `clearByName`, not a write with a past `expires`. If several cookies share the name, use `clearCookie`. On iOS and tvOS, a write without `httpOnly: true` can return `true` and still leave the cookie in the store.

- 29257d6: iOS WebKit cookie store calls no longer reject with `WEBKIT_TIMEOUT` because the main thread was blocked or the app was suspended for 15 seconds.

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
