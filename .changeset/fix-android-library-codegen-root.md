---
"react-native-nitro-cookies": patch
---

Android: limit library codegen to `src/` so release builds no longer fail in dex merging with duplicate `com.facebook.fbreact.specs.*` classes, and make `getAllList()` reject with its own method name in the `PLATFORM_UNSUPPORTED` message.
