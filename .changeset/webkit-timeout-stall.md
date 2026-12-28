---
"@nitro-cookies/react-native": patch
---

iOS WebKit cookie store calls no longer reject with `WEBKIT_TIMEOUT` because the main thread was blocked or the app was suspended for 15 seconds.
