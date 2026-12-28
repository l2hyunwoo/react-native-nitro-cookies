---
description: "Store a session cookie in React Native, read it back, build a request header, and remove it."
---

# Your first cookie

Store a cookie, read it back, and build a request header from it.
[Install](./installation) the library and run your rebuilt app first.
On Android, the device needs a working WebView provider, even if your app shows no WebView.

## 1. Store a cookie

Run this where you can use `await`, such as in the async handler of a test button:

```ts
import NitroCookies from "react-native-nitro-cookies";

const url = "https://api.example.com";

await NitroCookies.set(url, {
  name: "demo_session",
  value: "demo-token",
  path: "/",
  secure: true,
});
```

The cookie goes to the default store: the shared store on iOS and tvOS, or CookieManager on Android.
`demo-token` is only an example. For a real login, use the token that your server issued.

## 2. Read the value

```ts
const cookies = await NitroCookies.get(url);
const matches = cookies.demo_session?.value === "demo-token";
// true once the write is visible
```

`get` returns an object keyed by cookie name, or `{}` if no cookie matches.
If several cookies can share a name, use [`getList`](../reference/reading#getlist).

On Android, `set()` asks CookieManager to store the cookie but does not wait for the answer. The first read can therefore be empty. `await set()` does not tell you that the cookie was stored, so read it back before you use it for authentication:

```ts
async function waitForCookie(url: string, name: string, value: string) {
  for (let attempt = 0; attempt < 20; attempt++) {
    const cookies = await NitroCookies.get(url);
    if (cookies[name]?.value === value) return true;
    await new Promise<void>((resolve) => setTimeout(resolve, 100));
  }
  return false; // not visible after about 2 seconds
}
```

## 3. Build a request header

```ts
const header = await NitroCookies.getCookieHeader(url);
// Contains demo_session=demo-token
```

Pass the complete URL that you will request, including its path. To send the header, see [send request headers](../guides/request-headers).
Do not log real authentication cookies.

## 4. Remove the demonstration cookie

```ts
await NitroCookies.clearByName(url, "demo_session");
```

This works here because the name is unique and the path is `/`. If several cookies share the name, see [delete one cookie](../guides/scoped-deletion).

If the cookie is missing, see [troubleshooting](../guides/troubleshooting#a-write-succeeds-but-the-next-read-is-empty).
