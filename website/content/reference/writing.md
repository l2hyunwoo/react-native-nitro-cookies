# Write cookies

Write structured cookies or forward a raw Set-Cookie header.
Supply an absolute HTTP(S) URL and a cookie domain compatible with its host.
For structured writes, missing `path` defaults to `/`; missing `domain` defaults to the URL host. On Android, a `__Host-` name gets no default domain.

`useWebKit` defaults to `false`. Only iOS asynchronous structured writes can select WebKit.
On Android, async writes wait for CookieManager. They resolve to `false` if it rejects a cookie, such as a `secure` cookie for an `http://` URL.
Earlier versions resolved to `true` in this case. Check the result if your app depends on the cookie. Sync writes return `true` even if CookieManager rejects the cookie.
On Android, async writes also save the cookies to disk before they resolve. Sync writes do not: call [flush](./lifecycle#flush) after them. Apple platforms save cookies on their own schedule.

If `expires` of a structured cookie is not an [ISO 8601 date and time with a timezone](./types#cookie), the write fails with `PARSE_ERROR` and stores nothing.
Earlier versions usually ignored such a value and stored a session cookie. To write a session cookie, omit `expires` or use an empty string.
This check does not apply to a raw Set-Cookie header; the platform reads its `Expires` attribute.

## setSync

```ts
setSync(url: string, cookie: Cookie): boolean
```

Write one cookie to the default store and return true when the native method completes without an exception. On Android, use `set` to find out whether the cookie was accepted.

## set

```ts
set(url: string, cookie: Cookie, useWebKit?: boolean): Promise<boolean>
```

Write one cookie to the selected store. On iOS WebKit, resolution follows the store completion callback. Android resolves to whether CookieManager accepted the cookie.

## setManySync

```ts
setManySync(url: string, cookies: Cookie[]): boolean
```

Submit several cookies to the default store. Domain validation runs before writes. This API does not promise transactional rollback for storage failures.

## setMany

```ts
setMany(url: string, cookies: Cookie[], useWebKit?: boolean): Promise<boolean>
```

Write several cookies to the selected store. Apple WebKit writes run through completion callbacks. On Android, the result is `false` if CookieManager rejects at least one cookie. The other cookies stay stored.

## setFromResponseSync

```ts
setFromResponseSync(url: string, value: string): boolean
```

Parse or forward raw Set-Cookie text into the default store. The value argument is a response header, not a request Cookie header. Parsing behavior follows the platform.

## setFromResponse

```ts
setFromResponse(url: string, value: string): Promise<boolean>
```

Asynchronous form of the raw response-header write. On Android, the result is `false` if CookieManager rejects at least one cookie. The other cookies stay stored. It has no useWebKit argument. Do not comma-join separate Set-Cookie headers; Expires values can contain commas.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
