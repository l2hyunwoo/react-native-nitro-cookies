---
description: "Reference for clearCookie, clearByName, clearAll, clearCookieSync, and clearByNameSync, with their platform behavior."
---

# Delete cookies

To delete one exact cookie, use `clearCookie` with its name, domain, and path. `clearByName` needs only the name, but it can delete a different cookie or leave one behind.
`useWebKit` defaults to `false`. In the methods that accept it, `true` selects the iOS WebKit store.

A `CookieIdentifier` needs `name` and a `path` that starts with `/`. Leave `domain` out only for a host-only cookie, which is sent to one host and not to its subdomains. If you pass `domain`, the cookie with that domain is deleted.
An invalid identifier fails with `PARSE_ERROR`, and a domain that does not match the URL fails with `DOMAIN_MISMATCH`. In both cases, no cookie is changed.

Before you delete a cookie, `await` the Promise that `set`, `setMany`, or `setFromResponse` returned for it. Otherwise, the deletion can finish first and the cookie stays.

To delete an `httpOnly` cookie, use `clearCookie` or `clearByName`. Do not write it again with a past `expires`. On iOS and tvOS, a write without `httpOnly: true` can return `true` and still leave the cookie in the store.

On Android, the asynchronous methods save the deletion to disk before they resolve. After a synchronous method, call [flush](./lifecycle#flush). Otherwise, the cookie can come back if the process ends first.

## clearCookieSync

```ts
clearCookieSync(url: string, identifier: CookieIdentifier): void
```

**Added in 1.3.0.** Deletes the cookie with this name, domain, and path from the default store. On iOS and tvOS, nothing happens if there is no such cookie. On Android, the deletion is only requested: the method does not wait for the result or tell you whether the cookie existed.

## clearCookie

```ts
clearCookie(url: string, identifier: CookieIdentifier, useWebKit?: boolean): Promise<void>
```

**Added in 1.3.0.** Deletes the cookie with this name, domain, and path from the selected store. On Android, the call waits for CookieManager and fails if it does not accept the change. It cannot tell you whether the cookie existed. To delete a Secure cookie, use an HTTPS URL.

## clearByNameSync

```ts
clearByNameSync(url: string, name: string): boolean
```

Deletes a cookie from the default store by name. On iOS and tvOS, it deletes the first match. On Android, it tries to delete the cookie whose path is `/` and whose domain is the host of the URL. A result of `true` does not mean that the cookie you wanted is gone.

## clearByName

```ts
clearByName(url: string, name: string, useWebKit?: boolean): Promise<boolean>
```

Does the same asynchronously, and can use the iOS WebKit store. If several cookies share the name under different paths or domains, use `clearCookie` instead.

## clearAll

```ts
clearAll(useWebKit?: boolean): Promise<boolean>
```

Deletes every cookie in the selected store, including those of other sites. It takes no URL. On iOS and tvOS, it returns `true` when it finishes. On Android, it returns whether CookieManager removed any cookies. Use it only when you want to empty the store.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
