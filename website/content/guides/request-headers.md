---
description: "Build a Cookie header from the native store for a request that your networking code sends."
---

# Send request headers

Build the `Cookie` header for a request that you send yourself.

React Native's built-in `fetch` already sends the cookies in the default store, so most `fetch` calls do not need this. Build the header yourself when:

- your HTTP client does not send the cookies in the default store, or
- on iOS, the cookie is in the WebKit store, for example after a login in a WebView.

## Read, then send

```ts
import NitroCookies from "react-native-nitro-cookies";

const url = "https://api.example.com/admin/profile";
const cookieHeader = await NitroCookies.getCookieHeader(url);

const response = await fetch(url, {
  credentials: "omit",
  headers: cookieHeader ? { Cookie: cookieHeader } : {},
});
```

`credentials: "omit"` stops the built-in `fetch` from adding cookies itself. Without it, the header can contain the same cookies twice on iOS. With it, `fetch` also does not store the cookies of the response.

When you put a login cookie in a header yourself, make sure that the address does not redirect the request elsewhere.

`getCookieHeader` reads the default store. For the iOS WebKit store, call `getCookieHeader(url, true)`. To read the default store without a Promise, call `getCookieHeaderSync(url)`.

Pass the full URL, including its path. A cookie for `/admin` matches `/admin/profile`, but not `/administrator`. Secure cookies need HTTPS. The header also contains `httpOnly` cookies and every matching cookie that shares a name.
If no cookie matches, the result is `''`, and the example sends no `Cookie` header.

## Keep the destination consistent

The header is correct only for the URL that you passed. Build a new one when the URL changes.
Do not send the same authentication header to another host, including the target of a redirect. Your HTTP client decides whether it follows redirects and which headers it sends there.

Do not build a header from the results of `get` or `getList`. On iOS and tvOS, they can contain cookies that the request must not send. [Stores and scope](../concepts/storage#a-query-is-not-a-request-header) explains the difference, and [headers and responses](../reference/requests) lists the full signatures.

## Integrate with an HTTP client

With another client, such as axios, pass the same value in the [headers of each request](https://axios-http.com/docs/req_config).
Do not set it as a global default, because other requests can go to different hosts and paths.

Nitro Cookies does not share cookies with the client or store the cookies from its responses. It also does not change the client's credentials, redirects, or cookie settings. Check in the client's documentation, for the version you use, whether it adds or stores cookies itself.

For a login in a WebView, see [use a WebView store](./webviews).
If you will [delete only the login cookies](./scoped-deletion#log-out-without-clearing-unrelated-domains) at logout, remember which store, names, domains, and paths the login used.
