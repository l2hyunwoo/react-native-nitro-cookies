---
"@nitro-cookies/react-native": patch
---

iOS: keep one hidden web view on the default website data store so WebKit answers cookie store calls (such as `set`) in apps that have not created a web view yet.
