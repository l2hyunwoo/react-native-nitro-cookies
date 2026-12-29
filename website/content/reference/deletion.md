# Delete cookies

Use `clearByName` to remove every cookie with a name. Use `clearCookie` to remove one exact cookie.
`useWebKit` defaults to `false` and selects the iOS WebKit store where accepted.

A deletion identifier requires `name` and an absolute `path`. Omit `domain` only for host-only deletion; an explicit domain selects that scope.
Invalid selectors fail with `PARSE_ERROR`; incompatible domains fail with `DOMAIN_MISMATCH` before mutation.

Before you delete a cookie, `await` the Promise that `set`, `setMany`, or `setFromResponse` returned for it. Otherwise, the deletion can finish first and the cookie stays.

To delete an `httpOnly` cookie, use `clearCookie` or `clearByName`. Do not write it again with a past `expires`. On iOS and tvOS, a write without `httpOnly: true` can return `true` and still leave the cookie in the store.

On Android, async deletions save the change to disk before they resolve. After a sync deletion, call [flush](./lifecycle#flush); otherwise the cookie can return if the process ends first.

## clearCookieSync

```ts
clearCookieSync(url: string, identifier: CookieIdentifier): void
```

**Added in 1.3.0.** Delete the exact identity from the default store. Returns void. On Apple, a missing identity is a no-op. Android submits an expiration write without acknowledgment or existence reporting.

## clearCookie

```ts
clearCookie(url: string, identifier: CookieIdentifier, useWebKit?: boolean): Promise<void>
```

**Added in 1.3.0.** Delete the exact identity from the selected store. Android awaits write acceptance and rejects rejected writes. It cannot report whether the cookie existed. Use HTTPS for Secure cookies.

## clearByNameSync

```ts
clearByNameSync(url: string, name: string): boolean
```

Remove every cookie with this name from the default store. After `true`, `getSync(url)` does not return the name. `false` means that no cookie had the name.

- **Android:** Only cookies that the exact URL receives are removed. Use a URL with the cookie's path, and HTTPS for Secure cookies. If a cookie is still stored, the call fails with `STORAGE_ERROR`.
- **Apple:** Cookies in all paths of the matching domains are removed. For example, clearing a name for `api.example.com` also deletes a cookie with that name sent only to `example.com`.

This can remove a parent-domain cookie that other subdomains share. Earlier versions removed only one cookie and could leave the others. To remove only one cookie, use [clearCookie](#clearcookie).

## clearByName

```ts
clearByName(url: string, name: string, useWebKit?: boolean): Promise<boolean>
```

Asynchronous form of [clearByNameSync](#clearbynamesync). It accepts the iOS WebKit selection flag.

## clearAll

```ts
clearAll(useWebKit?: boolean): Promise<boolean>
```

Clear the entire selected store, including unrelated domains. There is no URL argument. Apple returns true after completion; Android returns whether CookieManager removed any cookies. Use only when clearing the whole store is intended.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
