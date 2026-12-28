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
| `session` | `api.example.com` | `/`      | Every path on `api.example.com`                  |
| `session` | `api.example.com` | `/admin` | `/admin` and the paths below it                  |
| `session` | `.example.com`    | `/`      | `example.com` and its subdomains, on every path  |

A cookie that goes to one host only is a host-only cookie. In the lists that iOS and tvOS return, a dot at the start of `domain` means that the cookie also goes to subdomains. A host-only cookie has no dot.

### Choose the domain to write {#leading-dot}

The same `domain` can have a different result on each platform. For a cookie without `httpOnly`:

| `domain` in `set`    | iOS, tvOS                                                                     | Android                         |
| -------------------- | ----------------------------------------------------------------------------- | ------------------------------- |
| `.example.com`       | `example.com` and its subdomains                                              | `example.com` and its subdomains |
| `example.com`        | `example.com` only                                                            | `example.com` and its subdomains |
| Not set              | The host of the URL only                                                      | The host of the URL and its subdomains |

If subdomains need the cookie, write the dot: `.example.com`. For example, suppose that you call `set` for `https://api.example.com` with the domain `example.com` and without `httpOnly`. On iOS and tvOS, `get` then returns the cookie, but `getCookieHeader` for that URL leaves it out.

To see which domain iOS or tvOS stored, call `getList` after the write. Use the same value when you [delete the cookie](../guides/scoped-deletion).

### Read cookies that share a name

`getList` returns every cookie, including those that share a name. `get` returns an object keyed by name, so only the last cookie with each name stays. Do not rely on the order of the results to choose a cookie.

On Android, the system returns only the names and values that it would send to the URL. Lists therefore have no `domain` or `path`. `get` fills `domain` with the host of the URL and `path` with `/`, and these can differ from the values that the cookie was stored with.

## A query is not a request header

On iOS and tvOS, `get` and `getList` choose cookies by domain. They can return cookies that a request would not send, such as cookies for another path, expired cookies, or `secure` cookies for an `http://` URL. `getCookieHeader` checks all of these conditions.
On Android, CookieManager chooses the cookies for the URL in both cases.

To send cookies, use [`getCookieHeader`](../guides/request-headers). To see which cookies exist or to [delete one](../guides/scoped-deletion), use `getList`.

## Security flags

A `secure` cookie is sent only over HTTPS. JavaScript in a web page cannot read an `httpOnly` cookie, but your React Native code can read it with this library.
Neither flag encrypts the cookie or moves it to secure storage. Keep authentication values out of logs and diagnostic data.
