# Use a WebView store

On iOS, pass `true` to access the default WebKit cookie store.
Await the write before navigating the WebView.

```ts
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com";
await NitroCookies.set(
  url,
  {
    name: "session",
    value: "server-issued-token",
    secure: true,
    path: "/",
  },
  true,
);

const cookies = await NitroCookies.get(url, true);
```

The `useWebKit` argument selects WebKit: it is the third argument to `set` and the second argument to `get`. Leaving it out selects Apple shared storage.
Use the same store when reading, writing, and deleting a login cookie.

## Integration boundaries

This package manages cookies. It does not create or configure a WebView, copy cookies between stores, or target an ephemeral WKWebsiteDataStore.
Configure your WebView library's data-store and cookie options separately.
Synchronous methods cannot access the WebKit store.

## Replace a cookie that a page has read

On iOS, a page that has already read a cookie through `document.cookie` can keep showing the old value after you replace the cookie with an `httpOnly` one, even after a reload. The new value is not shown.
Issue a new value on the server, invalidate the old one, and open a new WebView.

## Android and TV

Android operations always use CookieManager. The `useWebKit` argument does not select another Android store.
A missing, disabled, or updating WebView provider can make store operations fail with `WEBVIEW_UNAVAILABLE`.
Android TV devices may ship without a provider. Error detection does not supply a replacement cookie backend.

tvOS has shared storage but no WebKit implementation in this library.
Passing `true` rejects with `WEBKIT_UNAVAILABLE`. Use the default store on tvOS.

See [platform support](../reference/platforms) before sharing code across devices.
