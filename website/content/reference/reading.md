---
description: "Reference for get, getList, getAll, and getAllList, which read cookies as a dictionary or a list."
---

# Read cookies

Use `get` to look up a cookie by name, or `getList` to see every cookie that matches the URL, including those that share a name. If nothing matches, `get` returns `{}` and `getList` returns `[]`.

`useWebKit` defaults to `false`. On iOS, `true` selects the WebKit store. tvOS rejects `true`, and Android ignores the argument.

On iOS and tvOS, the methods that take a URL choose cookies by domain, so the result can contain cookies that a request would not send. To send cookies, use [`getCookieHeader`](./requests).
These methods skip a stored cookie whose domain is a public suffix, which is a domain such as `co.uk` that many sites share. To find and delete such a cookie, use [getAllList](#getalllist) and [clearCookie](./deletion#clearcookie).

## getSync

```ts
getSync(url: string): Cookies
```

Reads the default store and returns an object keyed by cookie name. If several cookies share a name, only the last one stays.

On Android, `domain` is the host of the URL and `path` is `/`, which can differ from the values that the cookie was stored with.

## get

```ts
get(url: string, useWebKit?: boolean): Promise<Cookies>
```

Reads the selected store asynchronously. The result has the same form as that of `getSync`.

## getListSync

```ts
getListSync(url: string): Cookie[]
```

**Added in 1.3.0.** Reads the default store and returns every cookie that matches the URL, including those that share a name. On iOS and tvOS, each entry has the stored domain and path. On Android, each entry has only `name` and `value`.

## getList

```ts
getList(url: string, useWebKit?: boolean): Promise<Cookie[]>
```

**Added in 1.3.0.** Reads the selected store asynchronously. The result has the same form as that of `getListSync`, in the order that the system returns.
On Android, an entry does not tell you the domain and path, so you cannot delete the cookie from the entry alone. Keep the values that you used to store it.

## getAll

```ts
getAll(useWebKit?: boolean): Promise<Cookies>
```

Reads all cookies in the selected iOS or tvOS store, for every domain. If several cookies share a name, only one of them stays, even if their domains differ. On Android, it rejects with `PLATFORM_UNSUPPORTED`.

## getAllList

```ts
getAllList(useWebKit?: boolean): Promise<Cookie[]>
```

**Added in 1.3.0.** Reads all cookies in the selected iOS or tvOS store and keeps those that share a name. Each entry has the stored domain and path. On Android, it rejects with `PLATFORM_UNSUPPORTED`.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
