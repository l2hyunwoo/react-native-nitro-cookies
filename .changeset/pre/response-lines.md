---
"@nitro-cookies/react-native": minor
---

`setFromResponse` and `setFromResponseSync` now store one cookie per line on iOS and tvOS, as on Android. They return `false` when a cookie in the value is not stored. Earlier versions returned `true`. On Android, only `setFromResponse` reports cookies that CookieManager rejects. Nothing is stored if a line has no `name=` before the first `;`, or if a later line starts with a cookie attribute such as `Max-Age=`. Check the result where your app depends on the cookies.
