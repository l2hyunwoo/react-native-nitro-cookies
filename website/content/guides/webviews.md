# Use a WebView store

On iOS, pass `true` to access the default WebKit cookie store.
On Android, `set` resolves to `false` if CookieManager rejects the cookie. Await the result and open the page in the WebView only if you get `true`.

```ts
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com";
const accepted = await NitroCookies.set(
  url,
  {
    name: "session",
    value: "server-issued-token",
    secure: true,
    path: "/",
  },
  true,
);

if (!accepted) throw new Error("Cookie rejected");
const cookies = await NitroCookies.get(url, true);
```

The `useWebKit` argument selects WebKit: it is the third argument to `set` and the second argument to `get`. Leaving it out selects Apple shared storage.
Use the same store when reading, writing, and deleting a login cookie.

Install `react-native-webview` separately for this example. If `set` resolves to `false` or its promise rejects, the current request shows an error and the WebView stays closed.

When the token changes, React mounts a new `SessionPage` with a pending request. If the token changes or the component unmounts, `current` prevents stale updates. It cannot cancel a native write or guarantee write order. Route all writes to the same session cookie through one queue. The queue lives outside the component, so it survives remounts. `sessionWrites` starts the next request only after the previous `set()` promise fulfills or rejects.

On iOS, `WEBKIT_TIMEOUT` rejects the promise without canceling the native write. After a timeout, the queue cannot guarantee that WebKit saves the cookie or that native writes finish in request order.

```tsx
import { useEffect, useState } from "react";
import { Text } from "react-native";
import { WebView } from "react-native-webview";
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com";
let sessionWrites = Promise.resolve();

export function AccountPage({ token }: { token: string }) {
  return <SessionPage key={token} token={token} />;
}

function SessionPage({ token }: { token: string }) {
  const [status, setStatus] = useState<"pending" | "ready" | "failed">("pending");

  useEffect(() => {
    let current = true;
    sessionWrites = sessionWrites.then(async () => {
      if (!current) return;
      try {
        const accepted = await NitroCookies.set(
          url,
          { name: "session", value: token, secure: true, path: "/" },
          true,
        );
        if (current) setStatus(accepted ? "ready" : "failed");
      } catch {
        if (current) setStatus("failed");
      }
    });
    return () => {
      current = false;
    };
  }, [token]);

  if (status === "failed") return <Text>Could not save the login cookie.</Text>;
  if (status !== "ready") return null;
  return <WebView source={{ uri: url }} style={{ flex: 1 }} />;
}
```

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
