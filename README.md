<img src="https://l2hyunwoo.github.io/react-native-nitro-cookies/nitro-cookies.png" width="144" alt="Nitro Cookies" />

# Nitro Cookies

Read, write, and delete native HTTP cookies in React Native on iOS, Android, and tvOS. Built with [Nitro Modules](https://nitro.margelo.com/).

[Documentation](https://l2hyunwoo.github.io/react-native-nitro-cookies/) · [한국어 문서](https://l2hyunwoo.github.io/react-native-nitro-cookies/ko/) · [API reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/) · [Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases)

[![npm version](https://img.shields.io/npm/v/react-native-nitro-cookies.svg?style=flat-square)](https://www.npmjs.com/package/react-native-nitro-cookies) [![CI](https://github.com/l2hyunwoo/react-native-nitro-cookies/actions/workflows/ci.yml/badge.svg)](https://github.com/l2hyunwoo/react-native-nitro-cookies/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](https://opensource.org/licenses/MIT)

Every call has TypeScript types, and most have a synchronous form.

React Native's built-in `fetch` already sends and stores cookies itself. If you only need `fetch` to keep a user logged in, you may not need this library.

## Installation

You need `react-native-nitro-modules >=0.35.0 <1.0.0` and a React Native version that works with it.

```sh
npm install react-native-nitro-cookies react-native-nitro-modules
# or
yarn add react-native-nitro-cookies react-native-nitro-modules
```

**iOS needs CocoaPods.** New React Native 0.89 apps use Swift Package Manager by default, so [switch the app to CocoaPods](https://l2hyunwoo.github.io/react-native-nitro-cookies/start/installation#ios) first. Then install the pods from your app's `ios/` directory:

```sh
bundle exec pod install
```

If your app does not use Bundler, run `pod install` instead.

On Android, autolinking adds the module.

Expo apps need a [development build](https://l2hyunwoo.github.io/react-native-nitro-cookies/start/expo-development-build) that contains both packages. Expo Go does not contain this module.

Rebuild and launch the native app on each platform. Reloading Metro does not add a native module.

## Quick start

Store a cookie and read it back. Run this inside an async function:

```typescript
import NitroCookies from "react-native-nitro-cookies";

const url = "https://example.com/account";

await NitroCookies.set(url, {
  name: "session",
  value: "server-issued-token",
  path: "/",
  secure: true,
});

const cookies = await NitroCookies.get(url);
```

On Android through 1.3.9, `await set()` can return `true` before CookieManager accepts the cookie. Read the cookie back to verify the write.

In the unreleased Android implementation, `await set()` returns `false` if CookieManager rejects the cookie, for example a `secure` cookie for an `http://` URL. `setSync()` cannot tell you this.
Check the result before you use the cookie for authentication.

## Before you use cookies

- **HttpOnly:** This flag stops JavaScript in a web page from reading the cookie through `document.cookie`. It does not hide the value from your React Native code, which can read it with this library.
- **iOS:** Synchronous methods use the shared store. Asynchronous methods that accept `useWebKit` can use the default WebKit store instead, but not a custom or ephemeral WebView store. Cookies are not copied between stores, so read from the store that you wrote to.
- **tvOS:** Only the shared store is available. `useWebKit: true` fails with `WEBKIT_UNAVAILABLE`.
- **Android:** The device needs an installed and enabled WebView provider, even if your app shows no WebView. This also applies to Android TV. The asynchronous methods save changes to disk before they resolve. After the synchronous ones, call `flush()`.
- **Deleting everything:** `clearAll()` deletes every cookie in the selected store, including those of other domains. Before you use it for logout or cleanup, check that your app can lose all of these cookies.

[Platform support](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/platforms) shows which methods work on each platform and the minimum versions.

## Guides and reference

- [Your first cookie](https://l2hyunwoo.github.io/react-native-nitro-cookies/start/first-cookie)
- [Stores and scope](https://l2hyunwoo.github.io/react-native-nitro-cookies/concepts/storage)
- [Use a WebView store](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/webviews)
- [Send request headers](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/request-headers)
- [Delete one cookie](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/scoped-deletion)
- [Migrate from @react-native-cookies/cookies](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/migration)
- [Errors](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/errors)
- [Skill for coding agents](https://l2hyunwoo.github.io/react-native-nitro-cookies/start/installation#coding-agents): `npx skills sync`
- Documentation for AI tools: [llms.txt](https://l2hyunwoo.github.io/react-native-nitro-cookies/llms.txt) · [llms-full.txt](https://l2hyunwoo.github.io/react-native-nitro-cookies/llms-full.txt)

## Contributing and example app

See [CONTRIBUTING](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/CONTRIBUTING.md) to set up the repository and run the checks.
The [example app](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/example/README.md) runs the library from the local source.
Published changes are listed in [GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases).

## Prior Art

This package is a from-scratch Nitro Modules implementation, not a fork, but its public API and behavior are modeled on [`@react-native-cookies/cookies`](https://github.com/react-native-cookies/cookies). Big thanks to its maintainers and contributors for the original implementation and long-term work on the project.

## Acknowledgement

- [This Week In React](https://thisweekinreact.com/)
  - [#261](https://thisweekinreact.com/newsletter/261#react-native)
- [NativeWeekly by beehiiv](https://nativeweekly.beehiiv.com/)
  - [Dec 5 2025: Issue 8](https://nativeweekly.beehiiv.com/p/dec-5-2025-issue-8)

## License

[MIT](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/LICENSE)

## Credits

Built with [Nitro Modules](https://nitro.margelo.com/) by [Marc Rousavy](https://github.com/mrousavy)
