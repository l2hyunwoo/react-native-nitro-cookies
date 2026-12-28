---
layout: home
title: Native cookies for React Native
home:
  title: "Native cookies.\nOne typed API."
  lead: Read, write, and delete HTTP cookies on iOS, Android, and tvOS. Many calls also have a synchronous form; WebKit and network calls return a Promise. Needs React Native 0.88 or later, and Swift Package Manager on iOS. NitroUI apps have a separate package.
  install: |-
    npm install @nitro-cookies/react-native@next \
      react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 \
      nitro-core@1.0.0-nightly.145.g8bde43445887
  mascot: { width: 640, height: 569 }
  actions:
    - { text: Install the library, link: /start/installation }
    - { text: Browse the API, link: /reference/ }
  tasksTitle: What do you want to do?
  tasks:
    - text: Store your first cookie
      link: /start/first-cookie
      details: Write a cookie, read it back, and build a request header.
    - text: Share a login with a WebView
      link: /guides/webviews
      details: Write the cookie to the store that your WebView reads.
    - text: Send cookies with a request
      link: /guides/request-headers
      details: Build a Cookie header for the exact URL.
    - text: Delete one cookie, not all of them
      link: /guides/scoped-deletion
      details: Match the name, domain, and path.
    - text: Replace @react-native-cookies/cookies
      link: /guides/migration
      details: Replace the package, then check what your app expects from cookies.
    - text: Find out why a cookie is missing
      link: /guides/troubleshooting
      details: Check the URL, the store, and the WebView provider.
---

<LibraryHome>

<div>

## Each platform keeps cookies in its own store

A cookie stays in the store where you wrote it, so read it from the same store.

React Native's built-in `fetch` already sends the cookies in the default store and saves new ones there. If you only need `fetch` to keep a user logged in, you may not need this library.

```ts
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://api.example.com";

await NitroCookies.set(url, {
  name: "session",
  value: "server-issued-token",
  path: "/",
  secure: true,
});
const cookies = await NitroCookies.get(url);
```

</div>

| Platform | Default store | With `useWebKit` |
| --- | --- | --- |
| iOS | Shared cookie storage | Default WebKit store |
| tvOS | Shared cookie storage | Error |
| Android | CookieManager | No effect |

</LibraryHome>
