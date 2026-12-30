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
| `write-result` | On Android, `true` from `setSync`, `setManySync`, or `setFromResponseSync` does not confirm that CookieManager accepted the cookies. `setFromResponseSync` can return `false` for invalid input. Use the async methods to check acceptance. For `info`, check how the caller uses the result. |
| `no-flush` | The app writes or deletes cookies with sync methods and never calls `flush()`. On Android, only the async methods save the change to disk before they finish. |
| `calls-not-visible` | An alias changes value or another function assigns it (`info`). Check which value the alias holds when the call runs. |

Add `--json` for tools. The exit code is 1 for errors and 2 if the check did not finish. The check does not follow a cookie manager that your app exports from its own module, and does not open `build`, `dist`, or symbolic links inside the folder.

## Review your assumptions

| Existing assumption                        | What to verify                                                 |
| ------------------------------------------ | -------------------------------------------------------------- |
| One cookie per name                        | Use list APIs if duplicate names matter.                  |
| A read result contains the original scope  | Android URL results cannot recover it. Retain the write scope. |
| Native and WebView cookies share a store   | Select the iOS WebKit store explicitly where needed.           |
| All Android devices have cookie storage    | Handle devices without a working WebView provider.             |
| Name-only removal targets a precise cookie | `clearByName` removes every match. Use scoped deletion for one. |
| Every platform supports every method       | Check `getAll`, WebKit, persistence, and session behavior.     |

## Check logout code after an update

`clearByName` removes every cookie with the name that `get` returns for the URL. Earlier versions removed only one cookie, or none on Android when its path or domain differed.
This can also remove a parent-domain cookie that other subdomains share. To remove only one cookie, use [clearCookie](../reference/deletion#clearcookie).

## Adopt synchronous methods deliberately

Sync methods do not return Promises and cannot access the iOS WebKit store.
Keep asynchronous calls where you need WebKit access or platform acknowledgment.
Do not replace all async calls solely because sync methods exist.

Verify authentication, logout, WebView navigation, and persistence on your target platforms.
Use the [error reference](../reference/errors) for the normalized error contract.

## Check writes after an update

Earlier versions reported some failed writes as successful.

- **Invalid `expires`:** The write fails with `PARSE_ERROR`. Earlier versions usually ignored the value and stored a session cookie. Send an ISO 8601 date and time with a timezone, or omit `expires`.
- **Rejected cookies on Android:** `set`, `setMany`, and `setFromResponse` resolve to `false`. Through 1.3.9, these methods returned `true` even on rejection. This change is unreleased. Check the result. For `secure` cookies, use an `https://` URL.
- **Saving to disk on Android:** Async writes and deletions resolve after the change is on disk, so each call takes longer. Write many cookies with one `setMany` call. After sync methods, call `flush()`.
- **Response cookies:** `setFromResponse` and `setFromResponseSync` return `false` when a cookie is not stored. On Android, only `setFromResponse` reports cookies that CookieManager rejects. Put each cookie on its own line. Empty lines and lines with only spaces or tabs are ignored. Lines containing only stray carriage returns (CR) and optional spaces or tabs are skipped and make the result `false`. The methods check all remaining lines before storing any cookies. Each must have `name=` before the first `;`. Only the first may start with a cookie attribute such as `Max-Age=`. If either check fails, nothing is stored.
