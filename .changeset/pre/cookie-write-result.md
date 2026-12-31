---
"@nitro-cookies/react-native": minor
---

Android async writes (`set`, `setMany`, `setFromResponse`) now wait for CookieManager and resolve to `false` when it rejects a cookie. Earlier versions always resolved to `true`. Check the result where your app depends on the cookie. `set` can now store `__Host-` cookies: use an HTTPS URL, `secure: true` and path `/`, and omit `domain`.
