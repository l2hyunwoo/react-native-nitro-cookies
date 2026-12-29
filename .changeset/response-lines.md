---
"react-native-nitro-cookies": minor
---

`setFromResponse` and `setFromResponseSync` now store one cookie per line on iOS and tvOS, as on Android. They return `false` when a cookie in the value is not stored. Earlier versions returned `true`. On Android, only `setFromResponse` reports cookies that CookieManager rejects. Empty lines and lines with only spaces or tabs are ignored. Lines containing only stray carriage returns (CR) and optional spaces or tabs are skipped and make the result `false`. The methods check all remaining lines before storing any cookies. Each must have `name=` before the first `;`. Only the first may start with a cookie attribute such as `Max-Age=`. If either check fails, nothing is stored. Check the result where your app depends on the cookies.
