---
"@nitro-cookies/react-native": patch
---

Check the cookie domain against the URL host more strictly when cookies are written and read, and ignore case in the comparison. Some cookies that were stored or returned before can now be rejected or skipped. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/next/reference/writing).
