<img src="https://l2hyunwoo.github.io/react-native-nitro-cookies/nitro-cookies.png" width="144" alt="Nitro Cookies" />

# Nitro Cookies

HTTP cookie management for React Native, built with [Nitro Modules](https://nitro.margelo.com/).

[Documentation](https://l2hyunwoo.github.io/react-native-nitro-cookies/) · [한국어 문서](https://l2hyunwoo.github.io/react-native-nitro-cookies/ko/) · [API reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/) · [Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases)

[![npm version](https://img.shields.io/npm/v/@nitro-cookies/react-native/next.svg?style=flat-square)](https://www.npmjs.com/package/@nitro-cookies/react-native) [![CI](https://github.com/l2hyunwoo/react-native-nitro-cookies/actions/workflows/ci.yml/badge.svg?branch=v2)](https://github.com/l2hyunwoo/react-native-nitro-cookies/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](https://opensource.org/licenses/MIT)

[한국어](./README-ko.md)

- Native cookie storage through Nitro Modules.
- Synchronous and asynchronous APIs.
- TypeScript types for cookie operations.
- One API for React Native apps and NitroUI apps.

> [!NOTE]
> This branch is the **2.x prerelease**. It is published under the `next` dist-tag and runs on Nitro 1.0 alpha builds.
> The stable 1.x package, `react-native-nitro-cookies`, is maintained on the `main` branch and is documented on the [documentation site](https://l2hyunwoo.github.io/react-native-nitro-cookies/).

## Packages and versions

| Package                                  | Host                            | Nitro runtime                                                                   | Minimum platforms               |
| ---------------------------------------- | ------------------------------- | ------------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 or later      | `react-native-nitro-modules` and `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                            | iOS 16, Android API 26          |
| `react-native-nitro-cookies` (1.x)       | React Native                    | `react-native-nitro-modules` `>=0.35.0 <1.0.0`                                  | iOS, tvOS, Android API 24       |

Use the exact Nitro version in the table. Other Nitro alpha builds are not tested.
The two packages use different Nitro versions because each NitroUI release pins one.

### Tested versions

| Package        | Host                | iOS                                  | Android                                                   |
| -------------- | ------------------- | ------------------------------------ | --------------------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: works. CocoaPods: not supported | Works with [one extra step](#react-native-089-on-android) |
| `react-native` | React Native 0.88.2 | SPM: works. CocoaPods: not supported | Works                                                     |
| `nitro-ui`     | NitroUI 0.8.0       | Works                                | Works                                                     |

On tvOS, the package was tested on a simulator with react-native-tvos 0.89.0-0. `npx react-native spm` in that version cannot download its prebuilt tvOS files, because it looks in the iOS Maven group. The test passed them through `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH` and `RN_DEPS_TARBALL_PATH`. The SPM setup also reads only `IPHONEOS_DEPLOYMENT_TARGET`, so set it to 16.0 together with `TVOS_DEPLOYMENT_TARGET`.

Both 2.x packages release with the same version number and expose the same API as 1.3.

## Installation for React Native

Install the package with its Nitro runtime:

```sh
npm install @nitro-cookies/react-native@next react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 nitro-core@1.0.0-nightly.145.g8bde43445887
```

[![Android: API 24+](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?style=flat-square&logo=android&logoColor=white)](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/platforms)

The iOS module builds through Swift Package Manager (SPM), not CocoaPods. It needs iOS 16 or later, and every native dependency of the app needs a `Package.swift`.

1. Set the app's iOS deployment target to 16.0 or later. Do this first, because the SPM setup copies the target.
2. From your app directory, link the Swift packages:

```sh
# The app uses CocoaPods:
npx react-native spm add --deintegrate
# The app already uses SPM (the default for new React Native 0.89 apps):
npx react-native spm update
```

Rebuild and launch the native app on either platform. Metro reload alone does not install a native module.

### React Native 0.89 on Android

This temporary step is only for 2.x prereleases on Android with React Native 0.89. The current Nitro v1 nightlies do not set the C++ flags that React Native 0.89 needs, so `react-native-nitro-modules` fails to build with `'folly/folly-config.h' file not found`. Add this to the end of your app's `android/build.gradle`:

```groovy
// Remove this block when a react-native-nitro-modules release sets these flags itself.
subprojects { subproject ->
    if (subproject.name == "react-native-nitro-modules") {
        subproject.plugins.withId("com.android.library") {
            subproject.android.defaultConfig.externalNativeBuild.cmake.cppFlags(
                "-DRN_SERIALIZABLE_STATE",
                "-DFOLLY_NO_CONFIG=1",
                "-DFOLLY_HAVE_CLOCK_GETTIME=1",
                "-DFOLLY_USE_LIBCPP=1",
                "-DFOLLY_CFG_NO_COROUTINES=1",
                "-DFOLLY_MOBILE=1",
                "-DFOLLY_HAVE_RECVMMSG=1",
                "-DFOLLY_HAVE_PTHREAD=1",
                "-DFOLLY_HAVE_XSI_STRERROR_R=1"
            )
        }
    }
}
```

To avoid this step, use React Native 0.88 (tested with 0.88.2). iOS and 1.x do not need it. This step has not been tested with Expo.

### Migrate from 1.x

1. Replace `react-native-nitro-cookies` with `@nitro-cookies/react-native`, and replace the Nitro runtime with the versions above.
2. Change imports from `react-native-nitro-cookies` to `@nitro-cookies/react-native`. The methods and types do not change.
3. Follow the iOS and Android steps above, and rebuild both native apps.

## Installation for NitroUI

Add the package to your NitroUI app with Bun:

```sh
bun add @nitro-cookies/nitro-ui@next
```

`nitro-ui prepare` links the module because its `nitro.json` declares the `bare` environment. `bun install`, `bun run ios`, and `bun run android` run that step. Rebuild the native app after you add the package.

```typescript
import NitroCookies from "@nitro-cookies/nitro-ui";
```

## Android first-call latency

On Android, the first cookie call in a process initializes `CookieManager` and the WebView provider. In release builds, the first `getListSync()` took 104 ms in a React Native app and 21 ms in a NitroUI app. On iOS, the slowest synchronous call in a NitroUI app was 2.3 ms.
Do not make the first cookie call during an animation or another time-critical frame.

## Quick start

Set and read a cookie:

```typescript
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com/account";

await NitroCookies.set(url, {
  name: "session",
  value: "server-issued-token",
  path: "/",
  secure: true,
});

const cookies = await NitroCookies.get(url);
```

On Android, `await set()` returns `false` if CookieManager rejects the cookie, such as a `secure` cookie for an `http://` URL.
Check the result before you use the cookie for authentication. `setSync()` cannot report a rejected cookie.

## Before you use cookies

- **HttpOnly:** This flag restricts browser `document.cookie` access. It does not hide cookie values returned by this native API from React Native JavaScript.
- **iOS:** Sync methods use shared storage. Async methods that accept `useWebKit` can select the default WebKit store; custom or ephemeral WebView stores cannot be selected. Read and write from the same store; cookies do not copy automatically.
- **tvOS:** Cookie store operations use shared storage. Selecting WebKit with `useWebKit: true` fails with `WEBKIT_UNAVAILABLE`.
- **Android:** Cookie storage requires an installed, enabled WebView provider, even without a visible WebView. This also applies to Android TV.
- **Global deletion:** `clearAll()` clears the entire selected store, including other domains. Review its scope before using it for logout or cleanup.

See [platform support](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/platforms) for the full API availability table and deployment requirements.

## Guides and reference

- [Your first cookie](https://l2hyunwoo.github.io/react-native-nitro-cookies/start/first-cookie)
- [Stores and scope](https://l2hyunwoo.github.io/react-native-nitro-cookies/concepts/storage)
- [WebView integration](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/webviews)
- [Request headers](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/request-headers)
- [Scoped deletion](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/scoped-deletion)
- [Migration from @react-native-cookies/cookies](https://l2hyunwoo.github.io/react-native-nitro-cookies/guides/migration)
- [Normalized errors](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/errors)
- [Skill for coding agents](https://l2hyunwoo.github.io/react-native-nitro-cookies/next/start/installation#coding-agents): `npx skills sync`
- AI documentation: [llms.txt](https://l2hyunwoo.github.io/react-native-nitro-cookies/llms.txt) · [llms-full.txt](https://l2hyunwoo.github.io/react-native-nitro-cookies/llms-full.txt)

## Contributing and example app

See [CONTRIBUTING](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/CONTRIBUTING.md) for workspace setup and validation.
The [example app](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/example/README.md) uses the local package source for native checks.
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
