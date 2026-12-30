# react-native-nitro-cookies

## 1.4.0

### Minor Changes

- 966e750: Add `npx react-native-nitro-cookies check`, which lists the calls to change when an app moves from `@react-native-cookies/cookies`, and a skill for coding agents.
- 53d5487: `clearByName` and `clearByNameSync` now remove every cookie with the name that `get` returns for the URL. Earlier versions removed only one cookie, or none on Android when its path or domain differed, and could still return `true`. This can remove a parent-domain cookie that other subdomains share. To remove only one cookie, use `clearCookie`. On Android, the call fails with `STORAGE_ERROR` if a cookie is still stored.
- 485d558: Reject an invalid `expires` with `PARSE_ERROR`. Earlier versions usually ignored it and stored a session cookie. ISO 8601 values without fractional seconds, such as `2030-01-01T00:00:00Z`, now work. To store a session cookie, omit `expires`.
- ffe7d47: Android async writes and deletions now save the change to disk before the Promise resolves. Earlier versions could lose a login or bring back a deleted cookie if the app process ended within about 30 seconds. Each call now waits for the disk, so write many cookies with `setMany`. Sync methods do not wait: call `flush()` after them.
- 6b0d853: Android async writes (`set`, `setMany`, `setFromResponse`) now wait for CookieManager and resolve to `false` when it rejects a cookie. Earlier versions always resolved to `true`. Check the result where your app depends on the cookie. `set` can now store `__Host-` cookies: use an HTTPS URL, `secure: true` and path `/`, and omit `domain`.
- 860d3ab: `setFromResponse` and `setFromResponseSync` now store one cookie per line on iOS and tvOS, as on Android. They return `false` when a cookie in the value is not stored. Earlier versions returned `true`. On Android, only `setFromResponse` reports cookies that CookieManager rejects. Empty lines and lines with only spaces or tabs are ignored. Lines containing only stray carriage returns (CR) and optional spaces or tabs are skipped and make the result `false`. The methods check all remaining lines before storing any cookies. Each must have `name=` before the first `;`. Only the first may start with a cookie attribute such as `Max-Age=`. If either check fails, nothing is stored. Check the result where your app depends on the cookies.

### Patch Changes

- 5b4738d: The Apple test script in this repository no longer collects simulator diagnostics after a run, and it can build and test in separate steps. The package code did not change.

## 1.3.9

### Patch Changes

- 90368d9: Simplify the Android implementation. Behavior and the public API are unchanged.
- 949ee01: Rewrite the README in plainer language and put the CocoaPods requirement before the pod installation step.
- b92e69d: Say in the npm description what the package does, and remove the `high-performance` keyword.
- b5df61a: Remove the contributor guides (`AGENTS.md`) from the npm package.
- b5df61a: iOS and tvOS: a cookie written with `httpOnly: true` and no `domain` is now stored for the URL host only, like a cookie without `httpOnly`. Set `domain` with a leading dot, such as `.example.com`, if subdomains need the cookie. The new cookie replaces the one that an earlier version stored for the same call. If you delete such a cookie with `clearCookie`, omit `domain` or use the value from `getList`. To cover users who have not written the cookie again since the update, delete both: once with the dotted host and once without `domain`. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/writing).

  `await` a write before you delete the cookie. Otherwise, the deletion can finish first and the cookie stays. With the iOS WebKit store, this happens more often the first time the app writes a cookie again that an earlier version stored.

  To delete an `httpOnly` cookie, use `clearCookie` or `clearByName`, not a write with a past `expires`. If several cookies share the name, use `clearCookie`. On iOS and tvOS, a write without `httpOnly: true` can return `true` and still leave the cookie in the store.

- e8a44ae: iOS WebKit cookie store calls no longer reject with `WEBKIT_TIMEOUT` because the main thread was blocked or the app was suspended for 15 seconds.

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
