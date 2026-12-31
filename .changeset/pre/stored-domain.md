---
"@nitro-cookies/react-native": patch
---

iOS and tvOS: a cookie written with `httpOnly: true` and no `domain` is now stored for the URL host only, like a cookie without `httpOnly`. Set `domain` with a leading dot, such as `.example.com`, if subdomains need the cookie. The new cookie replaces the one that an earlier version stored for the same call. If you delete such a cookie with `clearCookie`, omit `domain` or use the value from `getList`. To cover users who have not written the cookie again since the update, delete both: once with the dotted host and once without `domain`. See [the writing reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/reference/writing).

`await` a write before you delete the cookie. Otherwise, the deletion can finish first and the cookie stays. With the iOS WebKit store, this happens more often the first time the app writes a cookie again that an earlier version stored.

To delete an `httpOnly` cookie, use `clearCookie` or `clearByName`, not a write with a past `expires`. If several cookies share the name, use `clearCookie`. On iOS and tvOS, a write without `httpOnly: true` can return `true` and still leave the cookie in the store.
