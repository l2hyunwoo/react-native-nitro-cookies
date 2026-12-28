---
"@nitro-cookies/react-native": patch
---

iOS and tvOS: a cookie written with `httpOnly: true` and no `domain` is now stored for the URL host only, like a cookie without `httpOnly`. Set `domain` with a leading dot, such as `.example.com`, if subdomains need the cookie. The new cookie replaces the one that an earlier version stored for the same call. If you delete such a cookie with `clearCookie`, omit `domain` or use the value from `getList`. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/writing).
