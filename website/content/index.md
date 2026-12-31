---
layout: home
title: Native cookies for React Native
home:
  title: "Native cookies.\nOne typed API."
  lead: Read, write, and delete HTTP cookies on iOS, Android, and tvOS. Call synchronously, or await WebKit and network operations.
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
      details: Pick the store that your WebView uses.
    - text: Send cookies with a request
      link: /guides/request-headers
      details: Build a Cookie header for the exact URL.
    - text: Delete one cookie, not all of them
      link: /guides/scoped-deletion
      details: Match the name, domain, and path.
    - text: Replace @react-native-cookies/cookies
      link: /guides/migration
      details: Compare the calls and the differences in behavior.
    - text: Find out why a cookie is missing
      link: /guides/troubleshooting
      details: Check the URL, the store, and the WebView provider.
---

<LibraryHome>

<div>

## Each platform keeps cookies in its own store

Cookies do not move between stores. Read from the store that you wrote to.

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
