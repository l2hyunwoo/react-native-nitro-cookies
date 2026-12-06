---
"@nitro-cookies/react-native": patch
---

iOS WebKit cookie store calls now reject with `WEBKIT_TIMEOUT` when WebKit does not answer within 15 seconds, instead of leaving the promise pending forever.
