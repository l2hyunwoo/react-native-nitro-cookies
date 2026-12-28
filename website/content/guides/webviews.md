---
description: "Share login cookies with a WebView by reading and writing the default WebKit cookie store on iOS."
---

# Use a WebView store

To log a user in to a page in a WebView, write the login cookie to the store that the WebView reads, and then open the page.

On iOS, a WebView normally reads the default WebKit store, not the default store of this library. Pass `true` to use it:

```ts
import NitroCookies from "react-native-nitro-cookies";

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

This argument is `useWebKit`: the third argument of `set` and the second argument of `get`. Without it, iOS uses the shared store.
Use the same store each time you read, write, or delete the login cookie. Synchronous methods cannot use the WebKit store.

## Open the page after the write

This example uses `react-native-webview`, which you install separately. It shows the WebView only after `set` succeeds for the current token:

```tsx
import { useEffect, useState } from "react";
import { WebView } from "react-native-webview";
import NitroCookies from "react-native-nitro-cookies";

const url = "https://example.com";

export function AccountPage({ token }: { token: string }) {
  // The token whose cookie is written
  const [savedToken, setSavedToken] = useState<string | null>(null);

  useEffect(() => {
    let current = true;
    NitroCookies.set(
      url,
      { name: "session", value: token, secure: true, path: "/" },
      true,
    )
      .then(() => {
        if (current) setSavedToken(token);
      })
      .catch((error) => console.warn("Cookie not saved:", error.code));
    return () => {
      current = false;
      setSavedToken(null);
    };
  }, [token]);

  return savedToken === token ? (
    <WebView source={{ uri: url }} style={{ flex: 1 }} />
  ) : null;
}
```

On Android, `set` does not wait for CookieManager to accept the cookie. If the page needs the cookie on Android, [read it back](../start/first-cookie#_2-read-the-value) before you show the WebView.

## Replace a cookie that a page has read

On iOS, a page that has already read a cookie through `document.cookie` can keep showing the old value after you replace the cookie with an `httpOnly` one, even after a reload. The page does not show the new value.

Issue a new value on the server and invalidate the old one. If the server returned the new value to your app, write it to the same store and `await` the write. Then open a new WebView.

## Use a login from fetch

If the user logged in through React Native's built-in `fetch`, the cookies are in the default store. On iOS, `react-native-webview` can copy them: set its `sharedCookiesEnabled` prop to `true`. It copies the cookies in the shared store to the WebView before it loads a page.

Android needs no copy, because `fetch` and WebViews share CookieManager.

## Which store a WebView uses {#integration-boundaries}

Your WebView library decides which store a WebView uses. Nitro Cookies reaches only the default WebKit store. It does not create or configure WebViews or copy cookies between stores.

With `react-native-webview` 13.16.1 on iOS:

| Props                      | Store                                                |
| -------------------------- | ---------------------------------------------------- |
| Default                    | The default WebKit store. `useWebKit: true` reaches it |
| `incognito`                | A temporary store that Nitro Cookies cannot reach    |
| `sharedCookiesEnabled` with `cacheEnabled={false}` | A temporary store that Nitro Cookies cannot reach |

On Android, `incognito` in the same version deletes every cookie in CookieManager, including the ones you wrote with Nitro Cookies.

For another WebView library, check in its documentation whether it uses the default data store (`WKWebsiteDataStore.default()`).

## Android and TV

Android always uses CookieManager, so `useWebKit` has no effect there.
If the WebView provider is missing, disabled, or updating, calls can fail with `WEBVIEW_UNAVAILABLE`. Some Android TV devices have no provider, and you cannot store cookies on them.

On tvOS, only the shared store is available. Passing `true` rejects with `WEBKIT_UNAVAILABLE`, so leave the argument out.

If your app runs on several platforms, see [platform support](../reference/platforms).
