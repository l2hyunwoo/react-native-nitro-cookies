---
description: "How native cookie stores, names, domains, and paths decide which cookie your React Native app reads."
---

# Stores and scope

To find or delete a cookie, you need to know two things: which store it is in, and which domain and path it belongs to. The domain and path together are the cookie's scope. The name alone is not enough, because several cookies can share it.

## Choose a store

| Platform | Default store                  | `useWebKit: true`                                   |
| -------- | ------------------------------ | --------------------------------------------------- |
| iOS      | `HTTPCookieStorage.shared`     | `WKWebsiteDataStore.default().httpCookieStore`      |
| tvOS     | `HTTPCookieStorage.shared`     | Rejects with `WEBKIT_UNAVAILABLE`                   |
| Android  | `android.webkit.CookieManager` | Uses the same CookieManager; the flag has no effect |

In these docs, the two iOS stores are called the shared store and the WebKit store. React Native's built-in `fetch` uses the default store. [WebViews](../guides/webviews) on iOS normally use the WebKit store.

A cookie in one store does not appear in the other by itself. Synchronous methods always use the default store, so use an asynchronous method for the WebKit store. Your choice applies only to that call. It does not change which store your HTTP client or WebView uses.

An ephemeral (private) WKWebView has a store of its own, which this library cannot reach.

## Name, domain, and path

Cookies with the same name are separate cookies if their domain or path differs. For example, all of these can exist at the same time:

| Name      | Domain            | Path     | Sent to                                          |
| --------- | ----------------- | -------- | ------------------------------------------------ |
| `session` | `api.example.com` (host-only) | `/`      | Every path on `api.example.com`                  |
| `session` | `api.example.com` (host-only) | `/admin` | `/admin` and the paths below it                  |
| `session` | `.example.com`    | `/`      | `example.com` and its subdomains, on every path  |

A cookie that goes to one host only is a host-only cookie. In the lists that iOS and tvOS return, a dot at the start of `domain` means that the cookie also goes to subdomains. A host-only cookie has no dot.

### Choose the domain to write {#leading-dot}

If subdomains need the cookie, write a dot at the start of the domain: `.example.com`.

Other forms depend on the platform:

| `domain` in `set` | iOS, tvOS | Android |
| --- | --- | --- |
| Left out | The URL host only | The URL host and its subdomains |
| `example.com` | With `httpOnly: true`, `example.com` and its subdomains. Otherwise `example.com` only | `example.com` and its subdomains |
| `.example.com` | `example.com` and its subdomains | `example.com` and its subdomains |

On Android, a cookie whose name starts with `__Host-` goes to the URL host only when you leave `domain` out.

To see which domain iOS or tvOS stored, call `getList` after the write. Use the same value when you [delete the cookie](../guides/scoped-deletion).

### Read cookies that share a name

`getList` returns every cookie that matches the URL, including those that share a name. `get` returns an object keyed by name, so only the last cookie with each name stays. To see the cookies of every site on iOS or tvOS, use [`getAllList`](../reference/reading#getalllist). Do not rely on the order of the results to choose a cookie.

On Android, the system returns only the names and values that it would send to the URL. Lists therefore have no `domain` or `path`. `get` fills `domain` with the host of the URL and `path` with `/`, and these can differ from the values that the cookie was stored with.

## A query is not a request header

On iOS and tvOS, `get` and `getList` choose cookies by domain. They can return cookies that a request would not send, such as cookies for another path, expired cookies, or `secure` cookies for an `http://` URL. `getCookieHeader` checks all of these conditions.
On Android, CookieManager chooses the cookies for the URL in both cases.

To send cookies, use [`getCookieHeader`](../guides/request-headers). To see which cookies exist or to [delete one](../guides/scoped-deletion), use `getList`.

## Security flags

A `secure` cookie is sent only over HTTPS. JavaScript in a web page cannot read an `httpOnly` cookie, but your React Native code can read it with this library.
Neither flag encrypts the cookie or moves it to secure storage. Keep authentication values out of logs and diagnostic data.
