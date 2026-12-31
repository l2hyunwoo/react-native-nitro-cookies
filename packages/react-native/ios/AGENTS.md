<!-- Parent: ../AGENTS.md -->

# ios

`NitroCookies.swift` implements the generated `HybridNitroCookiesSpec` for iOS and tvOS.
The podspec at `../NitroCookies.podspec` defines deployment targets. iOS follows React Native; the podspec declares tvOS 13.4.
Test fixture deployment targets do not establish the library's minimum supported OS.

## Storage and threading

`HTTPCookieStorage.shared` handles synchronous methods and async methods with `useWebKit` false or omitted.
The default store supports iOS and tvOS, including `getAll` and `getAllList`.
iOS async methods can select `WKWebsiteDataStore.default().httpCookieStore` with `useWebKit: true`.
tvOS rejects WebKit selection with `WEBKIT_UNAVAILABLE`. The iOS WebKit availability guard requires iOS 11 or later.
The library does not copy cookies between these stores or target ephemeral WebKit stores.

WebKit helpers use `DispatchQueue.main.async` and `withCheckedContinuation` to access the store and await callbacks.
Preserve this main-thread access when changing WebKit methods. Other async work uses Nitro `Promise.async`.

## Cookie contracts

Apple URL queries select by domain. Request-header methods additionally select cookies eligible for the full request URL.
List methods preserve duplicate names and stored domain prefixes. Legacy results strip leading domain dots before dictionary conversion.
`setFromResponse*` reads one cookie per line and returns false if a cookie is not stored. A line without a name, or a later line that starts with a cookie attribute, stops the whole value.
`clearByName*` removes every cookie with the name whose domain matches the URL host, in all paths.
Scoped deletion matches name, path, and stored domain. An omitted identifier domain selects the URL host; missing identities are no-ops.
A leading domain dot denotes domain scope, not glob matching.

Preserve header-injection defenses and HttpOnly reparsing: `HTTPCookie(properties:)` does not set HttpOnly through a property key.
An HttpOnly write without a domain sends no `Domain` attribute, so it is host-only. It also removes the dotted-host cookie that earlier versions stored for the same call, but only if the store has the new cookie or the write deletes with a past `expires`. If the same call also writes the dotted host, that cookie stays.
HttpOnly restricts browser script access, but native reads can expose cookie values to React Native JavaScript.
`flush()` resolves without work. `removeSessionCookies()` performs no removal and resolves false.
Session lifetime follows the platform store lifecycle; app termination does not guarantee removal.

## Validation

Do not edit `../nitrogen/generated/`. Regenerate bridges from the root when the native interface changes.
Native tests live in `../../../.github/fixtures/apple/Tests/` and run on iOS and tvOS.
`CookieHeaderTests.swift` covers request eligibility, `CookieScopeTests.swift` lists and deletion, `CookieRuleTests.swift` validation and conversion.

After root dependencies and Nitrogen, run from the repository root:

```sh
bash .github/fixtures/apple/test.sh ios '<simulator-udid>'
bash .github/fixtures/apple/test.sh tvos '<simulator-udid>'
```

The script runs on the simulator you name.
For the example app harness, use `yarn example harness:ios` and check its configured simulator first.
