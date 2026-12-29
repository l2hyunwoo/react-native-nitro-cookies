---
description: "Reference for set, setMany, and setFromResponse, which write structured cookies or a Set-Cookie header."
---

# Write cookies

Use `set` to store a cookie from an object, or `setFromResponse` to store the text of a `Set-Cookie` header that your app received.
Pass a full HTTP(S) URL, and a cookie domain that matches its host. If you leave out `path`, it is `/`. If you leave out `domain`, it is the host of the URL, except for a `__Host-` name on Android, which gets no domain. To send the cookie to subdomains too, [write a dot at the start of the domain](../concepts/storage#leading-dot). Which hosts get a cookie without `domain` [depends on the platform](../concepts/storage#leading-dot).

On iOS and tvOS, an `httpOnly` cookie without `domain` replaces the cookie with the same name and path that is stored for the URL host and its subdomains. If one `setMany` or `setManySync` call writes both, both stay. Only `set`, `setSync`, `setMany`, and `setManySync` replace a cookie with a different domain in this way. `setFromResponse` and `setFromResponseSync` do not.

`useWebKit` defaults to `false`. You can write to the WebKit store only on iOS, and only with `set` and `setMany`.

On Android, `set`, `setMany`, and `setFromResponse` wait for CookieManager. They resolve to `false` if it rejects a cookie, for example a `secure` cookie for an `http://` URL. The other cookies of the call are stored. Earlier versions resolved to `true`, so check the result if your app needs the cookie. The synchronous methods cannot tell you about a rejected cookie and return `true`.

On Android, the asynchronous methods also save the cookies to disk before they resolve. The synchronous methods do not, so call [flush](./lifecycle#flush) after them. On iOS and tvOS, the system decides when to save cookies to disk.

Before you delete the cookie or write it again, `await` the first write. On iOS and tvOS, a write without `httpOnly: true` may not replace a stored `httpOnly` cookie with the same name, domain, and path, even when it returns `true`. To remove that cookie, [delete it](./deletion).

## Rejected values

These rules apply to `setSync`, `set`, `setManySync`, and `setMany`:

| Value                                                          | iOS, tvOS                                              | Android                                          |
| -------------------------------------------------------------- | ------------------------------------------------------ | ------------------------------------------------ |
| `;` in `name`, `value`, or `path`                              | `PARSE_ERROR` if `httpOnly` is true                    | `PARSE_ERROR`                                    |
| A control character in `name`, `value`, or `path`              | `PARSE_ERROR` for NUL                                  | `PARSE_ERROR` for all of them except tab         |
| An `httpOnly` cookie that Foundation cannot store as given     | `PARSE_ERROR`                                          | Not checked                                      |
| A `domain` that does not match the URL host                    | `DOMAIN_MISMATCH`                                      | `DOMAIN_MISMATCH`                                |
| A public suffix such as `com` or `co.uk` as `domain`           | `DOMAIN_MISMATCH`, unless it is the URL host itself    | Not stored. `set` and `setMany` resolve to `false`, `setSync` and `setManySync` return `true` |
| `expires` that is not an [ISO 8601 date and time with a timezone](./types#cookie) | `PARSE_ERROR`                       | `PARSE_ERROR`                                    |

Encode special characters first, for example with `encodeURIComponent`. The comparison between `domain` and the URL host ignores case.

If one of these checks fails with an error, nothing is stored. Earlier versions usually ignored an invalid `expires` and stored a session cookie. To store a session cookie, leave `expires` out or pass an empty string.
The check does not apply to a `Set-Cookie` header: the platform reads its `Expires` attribute.

## setSync

```ts
setSync(url: string, cookie: Cookie): boolean
```

Writes one cookie to the default store. It returns `true` if the native method finishes without an error. On Android, use `set` to find out whether the cookie was accepted.

## set

```ts
set(url: string, cookie: Cookie, useWebKit?: boolean): Promise<boolean>
```

Writes one cookie to the selected store. With the iOS WebKit store, the Promise resolves after WebKit reports that the write is complete. On Android, it resolves to `false` if CookieManager rejects the cookie.

## setManySync

```ts
setManySync(url: string, cookies: Cookie[]): boolean
```

Writes several cookies to the default store. It checks all of the cookies first and writes none of them if one fails a check in [the table](#rejected-values). On Android, a cookie with a public suffix as its domain passes these checks: it is not stored, but the others are. If storing fails later, the cookies that were already written can remain.

## setMany

```ts
setMany(url: string, cookies: Cookie[], useWebKit?: boolean): Promise<boolean>
```

Writes several cookies to the selected store and checks them first, like `setManySync`. With the iOS WebKit store, it waits for each write to complete. It resolves to `true` if there is no error. On Android, it resolves to `false` if CookieManager rejects at least one cookie. The other cookies are stored.

## setFromResponseSync

```ts
setFromResponseSync(url: string, value: string): boolean
```

Stores the cookies of a `Set-Cookie` response header in the default store. Do not pass a request `Cookie` header. The platform reads the attributes.

Put each cookie on its own line, separated by `\n` or `\r\n`. An empty value stores nothing and returns `true`.

Empty lines and lines with only spaces or tabs are ignored. Lines containing only stray carriage returns (CR) and optional spaces or tabs are skipped and make the result `false`.

The following rules apply to the remaining lines in order. The name checks run even on lines with control characters. The result is `false` when a cookie is not stored.

- **A line has no `name=` before the first `;`:** Nothing in the value is stored.
- **A line after the first remaining line starts with a cookie attribute, such as `Max-Age=`:** Nothing in the value is stored, because one cookie was split over several lines.
- **A line passes the checks above but contains a control character other than tab:** That cookie is not stored. The others are.
- **The `Domain` attribute does not match the URL host, or is a public suffix such as `co.uk`:** That cookie is not stored. The others are. On Android, only the asynchronous method tells you this.

On Android, `setFromResponseSync` cannot tell you about a cookie that CookieManager rejects, such as a `Secure` cookie for an `http://` URL.

Earlier versions returned `true` in these cases, and iOS and tvOS stored nothing from a value with several lines.

## setFromResponse

```ts
setFromResponse(url: string, value: string): Promise<boolean>
```

Does the same asynchronously. On Android, it also resolves to `false` if CookieManager rejects at least one cookie. The other cookies are stored. It has no `useWebKit` argument, so on iOS it always writes to the shared store. Do not join several `Set-Cookie` headers with commas, because an `Expires` value can contain a comma.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
