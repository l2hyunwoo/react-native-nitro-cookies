# Write cookies

Write structured cookies or forward a raw Set-Cookie header.
Supply an absolute HTTP(S) URL and a cookie domain compatible with its host.
For structured writes, missing `path` defaults to `/`; missing `domain` defaults to the URL host. On Android, a `__Host-` name gets no default domain.

The `domain` argument decides which hosts receive the cookie:

| `domain`       | iOS and tvOS                                                      | Android                       |
| -------------- | ----------------------------------------------------------------- | ----------------------------- |
| Omitted        | The URL host only                                                 | The URL host and subdomains   |
| `example.com`  | `httpOnly: true`: with subdomains. Otherwise: `example.com` only. | `example.com` with subdomains |
| `.example.com` | `example.com` with subdomains                                     | `example.com` with subdomains |

Use a leading dot when subdomains need the cookie. It has the same meaning on every platform.
On iOS and tvOS, an `httpOnly` cookie written without a `domain` also replaces the cookie with the same name and path that is stored for the URL host with subdomains. If one `setMany` or `setManySync` call writes both, both stay.

A cookie `name`, `value`, or `path` cannot contain `;`. Android rejects it with `PARSE_ERROR` for every structured write; iOS and tvOS reject it when `httpOnly` is true.
Android also rejects control characters other than tab in these fields. iOS and tvOS reject a NUL character.
iOS and tvOS also reject an `httpOnly` cookie that Foundation cannot store as given. Encode special characters first, for example with `encodeURIComponent`.

The comparison between `domain` and the URL host ignores case.
On Apple platforms, a public suffix such as `com` or `co.uk` fails with `DOMAIN_MISMATCH`, unless it is the URL host itself.
Android does not store such a cookie either: async writes resolve to `false`, and sync writes return `true`.

`useWebKit` defaults to `false`. Only iOS asynchronous structured writes can select WebKit.
On Android, async writes wait for CookieManager. They resolve to `false` if it rejects a cookie, such as a `secure` cookie for an `http://` URL.
Earlier versions resolved to `true` in this case. Check the result if your app depends on the cookie. Sync writes return `true` even if CookieManager rejects the cookie.
On Android, async writes also save the cookies to disk before they resolve. Sync writes do not: call [flush](./lifecycle#flush) after them. Apple platforms save cookies on their own schedule.

Before you delete the cookie or write it again, `await` the first write. On iOS and tvOS, a write without `httpOnly: true` may not replace a stored `httpOnly` cookie with the same name, domain, and path, even when it returns `true`. To remove that cookie, [delete it](./deletion).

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

Submit several cookies to the default store. Validation of every cookie runs before writes. This API does not promise transactional rollback for storage failures.

## setMany

```ts
setMany(url: string, cookies: Cookie[], useWebKit?: boolean): Promise<boolean>
```

Write several cookies to the selected store. Apple WebKit writes run through completion callbacks. On Android, the result is `false` if CookieManager rejects at least one cookie. The other cookies stay stored.

## setFromResponseSync

```ts
setFromResponseSync(url: string, value: string): boolean
```

Store cookies from raw Set-Cookie text in the default store. The value argument is a response header, not a request Cookie header. The platform parses the attributes.

Put each cookie on its own line, separated by `\n` or `\r\n`. An empty value stores nothing and returns `true`.

The result is `false` when a cookie is not stored:

- **A line has no `name=` before the first `;`:** Nothing in the value is stored.
- **A line after the first starts with a cookie attribute, such as `Max-Age=`:** Nothing in the value is stored, because one cookie was split over several lines.
- **A line contains a control character other than tab:** That cookie is not stored. The others are.
- **The `Domain` attribute does not match the URL host, or is a public suffix such as `co.uk`:** That cookie is not stored. The others are. On Android, only the async method reports this.

On Android, `setFromResponseSync` cannot report a cookie that CookieManager rejects, such as a `Secure` cookie for an `http://` URL.

Earlier versions returned `true` in these cases, and iOS and tvOS stored nothing from a value with several lines.

## setFromResponse

```ts
setFromResponse(url: string, value: string): Promise<boolean>
```

Asynchronous form of [setFromResponseSync](#setfromresponsesync). On Android, the result is also `false` if CookieManager rejects at least one cookie. The other cookies stay stored. It has no useWebKit argument. Do not comma-join separate Set-Cookie headers; Expires values can contain commas.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
