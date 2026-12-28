---
description: "Replace @react-native-cookies/cookies with react-native-nitro-cookies, and check what behaves differently."
---

# Migrate an existing app

Nitro Cookies follows the familiar asynchronous cookie API from `@react-native-cookies/cookies`.
Replace the import, then verify your app's store and platform assumptions.

## Replace the native dependency

Install both packages from the [installation guide](../start/installation), remove the previous native cookie package, and rebuild the app.

```diff
- import CookieManager from '@react-native-cookies/cookies';
+ import CookieManager from 'react-native-nitro-cookies';
```

Keeping the local name can reduce changes at call sites. It does not prove every old behavior matches.

## Find the calls to change {#find-the-calls-to-change}

Run this in your app folder. It only reads files.

```sh
npx react-native-nitro-cookies check
```

It lists the file, line, and fix for each of these:

| Rule | Why |
| --- | --- |
| `old-import` | The file still loads the old package. |
| `write-result` | On Android, `set` and `setFromResponse` resolve to `true` without waiting for the system. `@react-native-cookies/cookies` returned the system's answer. `info` means that the result goes to other code, so check the caller. |
| `no-flush` | The app never calls `flush()`. `@react-native-cookies/cookies` called it on Android after `set`, `setFromResponse`, and `clearAll`. |
| `calls-not-visible` | A name for the cookie manager gets another value (`info`). Read the calls that use it yourself. |

Add `--json` for tools. The exit code is 1 for errors and 2 if the check did not finish. The check does not follow a cookie manager that your app exports from its own module, and does not open `build`, `dist`, or symbolic links inside the folder.

## Review your assumptions

| Existing assumption                        | What to verify                                                 |
| ------------------------------------------ | -------------------------------------------------------------- |
| One cookie per name                        | Use list APIs if duplicate names matter.                  |
| A read result contains the original scope  | Android URL results cannot recover it. Retain the write scope. |
| Native and WebView cookies share a store   | Select the iOS WebKit store explicitly where needed.           |
| All Android devices have cookie storage    | Handle devices without a working WebView provider.             |
| Name-only removal targets a precise cookie | Use scoped deletion for overlapping identities.           |
| Every platform supports every method       | Check `getAll`, WebKit, persistence, and session behavior.     |

## Adopt synchronous methods deliberately

Sync methods do not return Promises and cannot access the iOS WebKit store.
Keep asynchronous calls where you need WebKit access or platform acknowledgment.
Do not replace all async calls solely because sync methods exist.

Verify authentication, logout, WebView navigation, and persistence on your target platforms.
Use the [error reference](../reference/errors) for the normalized error contract.
