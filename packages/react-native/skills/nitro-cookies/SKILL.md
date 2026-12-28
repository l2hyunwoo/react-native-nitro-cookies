---
name: nitro-cookies
description: Read, write, and delete HTTP cookies in React Native with @nitro-cookies/react-native, or move an app from @react-native-cookies/cookies or react-native-nitro-cookies 1.x. Use for login cookies, WebView cookie stores, and cookies that are missing after a write.
license: MIT
---

# Nitro Cookies

This file describes the installed version. Types and JSDoc are in `src/index.ts` and `src/types.ts` of this package.

## When to use it

- The app reads, writes, or deletes cookies from JavaScript on iOS, Android, or tvOS.
- The app uses `@react-native-cookies/cookies`, which is archived.
- A cookie must be read synchronously, before the first render.

## When to use something else

- `fetch` already sends and stores server cookies. Do not add this package only to stay logged in.
- For secrets that are not cookies, use the Keychain or Keystore.
- This package does not manage WebView profiles or private WebView sessions. Use a library that does if the app needs separate stores.
- The app must stay on CocoaPods or on `react-native-nitro-modules` 0.x: use the stable package, `react-native-nitro-cookies`.
- Expo Go and web do not work. This version is not tested with Expo.
- NitroUI apps use `@nitro-cookies/nitro-ui`, which has the same API.

## Set up

1. Install `@nitro-cookies/react-native@next`, `react-native-nitro-modules`, and `nitro-core`. Use the exact Nitro versions from this package's `peerDependencies`. This version is a prerelease.
2. iOS needs Swift Package Manager and a deployment target of 16.0 or later. Set the target first. Then run `npx react-native spm update`, or `npx react-native spm add --deintegrate` if the app uses CocoaPods. The second command removes CocoaPods from the app, so ask the user first. Every native dependency needs a `Package.swift`.
3. Android with React Native 0.89 needs temporary C++ flags in `android/build.gradle`. Without them the build fails with `folly/folly-config.h file not found`. Copy them from the [installation guide](https://l2hyunwoo.github.io/react-native-nitro-cookies/next/start/installation#react-native-0-89-on-android).
4. Rebuild the native app. A Metro reload is not enough.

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
   + import CookieManager from '@nitro-cookies/react-native';
   ```

2. Run the check below and handle each result.
3. The old package called `flush()` on Android after `set`, `setFromResponse`, and `clearAll`. Add the call where cookies must survive.
4. On Android, `clearByName` always failed in the old package, and `getFromResponse` returned the URL. Both now do their work, so review code that worked around them.
5. Remove the old package, change `jest.mock()` calls, and rebuild.

## Upgrade from react-native-nitro-cookies 1.x

Replace the package and the imports, then follow the setup steps. The methods and types are the same.

## Check the app

```sh
npx -p @nitro-cookies/react-native nitro-cookies check --json
```

It lists imports of the old packages, writes that depend on the old result, a missing `flush()`, and names that get another value, whose calls you must read yourself. It only reads files. It does not follow a cookie manager that the app passes through its own module, so search for wrappers yourself. Exit code 1 means errors, and 2 means that the check did not finish.

Docs: https://l2hyunwoo.github.io/react-native-nitro-cookies/next/ (plain text for agents: `llms.txt`)
