---
description: "Reference for getCookieHeader and getFromResponse, which build request headers and read response cookies."
---

# Headers and responses

`getCookieHeader` reads the store and builds the header for a request. `getFromResponse` sends a GET request itself and returns the cookies of the response. It does not read a `Response` object that your app already has.

Pass the exact HTTP(S) URL of the request. If there are no cookies, the header methods return `''`, `getFromResponse` returns `{}`, and `getFromResponseList` returns `[]`.

## getCookieHeaderSync

```ts
getCookieHeaderSync(url: string): string
```

Returns a ready-to-send `Cookie` header from the default store. On iOS and tvOS, it contains the cookies that have not expired and whose host, path, and `secure` setting match the URL. On Android, CookieManager chooses them. If several matching cookies share a name, the header contains all of them.

## getCookieHeader

```ts
getCookieHeader(url: string, useWebKit?: boolean): Promise<string>
```

Returns the same header asynchronously. `useWebKit` defaults to `false`; on iOS, `true` reads the WebKit store. tvOS rejects `true`. The header can contain `httpOnly` cookies.

## getFromResponse

```ts
getFromResponse(url: string): Promise<Cookies>
```

Sends a native GET request and returns the cookies of the response as an object keyed by name. You cannot add request headers or a body, so do not use it as a general HTTP client. Whether the cookies are also stored depends on the platform.

## getFromResponseList

```ts
getFromResponseList(url: string): Promise<Cookie[]>
```

**Added in 1.3.0.** Sends the same request as `getFromResponse` but returns a list, which keeps the cookies that share a name. Each entry has the fields that could be read from the header. The platform decides how redirects are handled and whether cookies are stored automatically.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
