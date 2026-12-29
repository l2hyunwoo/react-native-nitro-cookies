---
description: "The Cookie, Cookies, CookieIdentifier, and CookieError types of react-native-nitro-cookies."
---

# Types

Import types from the package root. When you read cookies, optional fields can be missing.

## Cookie

```ts
interface Cookie {
  name: string;
  value: string;
  path?: string;
  domain?: string;
  version?: string;
  expires?: string;
  secure?: boolean;
  httpOnly?: boolean;
}
```

| Field           | Meaning                                                                                                                                               |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `name`, `value` | Required when you write a cookie.                                                                                                                     |
| `path`          | Defaults to `/` when writing. Missing in the lists that Android returns.                                                                             |
| `domain`        | Defaults to the URL host when writing, except for `__Host-` names on Android. To send the cookie to subdomains, [write a dot at the start](../concepts/storage#leading-dot). Lists on iOS and tvOS keep the dot. Missing in the lists that Android returns.                                     |
| `version`       | Optional field from older APIs. It has no effect when you write a cookie.                                                                                       |
| `expires`       | ISO 8601 date and time with seconds and a timezone, such as `2030-01-01T00:00:00Z`. You can leave out fractional seconds. The timezone is `Z` or an offset from `-12:59` to `+14:00`. Any other text fails with `PARSE_ERROR`. Leave the field out, or pass an empty string, for a session cookie. The store decides how long a session cookie lasts. |
| `secure`        | Sends the cookie only over HTTPS.                                                                                                                   |
| `httpOnly`      | Stops JavaScript in web pages from reading the cookie. This library can still read it.                                                                                    |

The interface has no `SameSite` or `Max-Age` field. If you store a `Set-Cookie` header, the platform decides how to handle these attributes, and you cannot read all of them back.

## Cookies

```ts
type Cookies = Record<string, Cookie>;
```

The keys are cookie names. If several cookies share a name, a later one replaces an earlier one.
To keep all of them, use a method that returns `Cookie[]`, such as `getList`.

## CookieIdentifier

**Added in 1.3.0.** Used by `clearCookie` and `clearCookieSync`.

```ts
interface CookieIdentifier {
  name: string;
  path: string;
  domain?: string;
}
```

`path` is required and must start with `/`. Without `domain`, the host-only cookie of the URL host is deleted. With `domain`, the cookie stored with that domain is deleted.
On Android, reading a cookie does not tell you its domain and path, so keep the values that you used to store it.
[Delete one cookie](../guides/scoped-deletion) explains which `domain` to pass if you stored the cookie without one.

## CookieError

```ts
interface CookieError extends Error {
  code: CookieErrorCode | string;
  cause?: unknown;
  url?: string;
  cookieName?: string;
}
```

This is a TypeScript interface, not a class, so you cannot check for it with `instanceof CookieError`.
`cause` is the original error. The message and the stack, if there is one, are copied from it.
See [errors](./errors) for the values of `CookieErrorCode`.
