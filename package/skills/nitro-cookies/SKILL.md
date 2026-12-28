---
name: nitro-cookies
description: Read, write, and delete HTTP cookies in React Native with react-native-nitro-cookies, or move an app from @react-native-cookies/cookies. Use for login cookies, WebView cookie stores, and cookies that are missing after a write.
license: MIT
---

# Nitro Cookies

This file describes the installed version. Types and JSDoc are in `src/index.tsx` and `src/types.ts` of this package.

## When to use it

- The app reads, writes, or deletes cookies from JavaScript on iOS, Android, or tvOS.
- The app uses `@react-native-cookies/cookies`, which is archived.
- A cookie must be read synchronously, before the first render.

## When to use something else

- `fetch` already sends and stores server cookies. Do not add this package only to stay logged in.
- For secrets that are not cookies, use the Keychain or Keystore.
- This package does not manage WebView profiles or private WebView sessions. Use a library that does if the app needs separate stores.
- Expo Go and web do not work. Expo apps need a development build.

## Set up

1. Install `react-native-nitro-cookies` and `react-native-nitro-modules`.
2. iOS needs CocoaPods. This version does not support Swift Package Manager, which new React Native 0.89 apps use by default. Create the app with `--skip-spm`, or run `npx react-native spm deinit` and then `pod install`.
3. Rebuild the native app. A Metro reload is not enough.

## Common mistakes

- **Wrong store on iOS.** WebViews with the default data store use the WebKit store. `useWebKit` cannot reach a private (incognito) or custom data store. Pass `useWebKit` to every call for that cookie: `set(url, cookie, true)`, `get(url, true)`. The default is the store that `fetch` uses. Synchronous methods and `setFromResponse` cannot use WebKit. tvOS rejects `true`. Android has one store and ignores the argument.
- **Trusting the result of a write on Android.** `set`, `setMany`, and `setFromResponse` resolve to `true` without waiting for the system. A read right after the write can miss the cookie.
- **Losing cookies when Android stops the app.** Call `await NitroCookies.flush()` after login and logout. On iOS it does nothing.
- **Deleting by name on Android.** `clearByName` only removes a cookie with the path `/` and the host of the URL. For other cookies, call `clearCookie(url, { name, path, domain })` with the values used for the write. If `set` or `setMany` had no `domain`, pass the host of the URL, because Android stores the cookie with that domain. Android reads return only the name and value, so keep the path and domain yourself.
- **Storing raw values.** `;`, control characters, and, for `httpOnly` cookies on iOS, special characters can fail with `PARSE_ERROR`. Encode the value first, for example with `encodeURIComponent`, and decode it after a read. The server must expect the encoded value.
- **Setting a domain that does not match the URL.** The write fails with `DOMAIN_MISMATCH`. A public suffix such as `co.uk` is never stored: iOS rejects it, and Android still returns `true`.
- **Expecting a cookie without `domain` to stay on one host.** On Android, `set` and `setMany` then use the host of the URL as the domain, so subdomains also get the cookie. For a cookie of one host only, call `setFromResponse` with a `Set-Cookie` value that has no `Domain`, and delete it with `clearCookie` without `domain`.
- **Trusting `true` from `setFromResponse`.** It skips cookies with another domain or with control characters and still returns `true`. Read the cookie back. On iOS, a line break in the header means that nothing is stored, so pass one `Set-Cookie` value for each call.
- **Two cookies with one name.** `get` returns an object keyed by name, so one hides the other. Use `getList`.
- **iOS-only and Android-only calls.** `getAll` rejects on Android. `removeSessionCookies` removes nothing on iOS.
- **Building a request header by hand.** Use `getCookieHeader(url)`.

## Migrate from @react-native-cookies/cookies

1. Install this package and replace the import. The default export has the same method names:

   ```diff
   - import CookieManager from '@react-native-cookies/cookies';
   + import CookieManager from 'react-native-nitro-cookies';
   ```

2. Run the check below and handle each result.
3. The old package called `flush()` on Android after `set`, `setFromResponse`, and `clearAll`. Add the call where cookies must survive.
4. On Android, `clearByName` always failed in the old package, and `getFromResponse` returned the URL. Both now do their work, so review code that worked around them.
5. Remove the old package, change `jest.mock()` calls, and rebuild.

## Check the app

```sh
npx react-native-nitro-cookies check --json
```

It lists imports of the old package, writes that depend on the old result, a missing `flush()`, and names that get another value, whose calls you must read yourself. It only reads files. It does not follow a cookie manager that the app passes through its own module, so search for wrappers yourself. Exit code 1 means errors, and 2 means that the check did not finish.

Docs: https://l2hyunwoo.github.io/react-native-nitro-cookies/ (plain text for agents: `llms.txt`)
