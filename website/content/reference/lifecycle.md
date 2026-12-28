---
description: "On Android, save cookies to disk with flush and remove session cookies."
---

# Persistence and sessions

These methods change or save cookies only on Android. On iOS and tvOS, they do nothing, so you can call them in shared code.
They do not take a URL or a `useWebKit` argument.

## flush

```ts
flush(): Promise<void>
```

On Android, calls `CookieManager.flush()` to save the current cookies to disk. On iOS and tvOS, it resolves without doing anything, and it does not save the WebKit store.

## removeSessionCookies

```ts
removeSessionCookies(): Promise<boolean>
```

On Android, deletes the cookies that have no expiration date and returns whether the system removed any. On iOS and tvOS, it deletes nothing and returns `false`.

[Types](./types) · [Errors](./errors) · [Platform support](./platforms)
