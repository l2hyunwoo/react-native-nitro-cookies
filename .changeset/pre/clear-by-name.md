---
"@nitro-cookies/react-native": minor
---

`clearByName` and `clearByNameSync` now remove every cookie with the name that `get` returns for the URL. Earlier versions removed only one cookie, or none on Android when its path or domain differed, and could still return `true`. This can remove a parent-domain cookie that other subdomains share. To remove only one cookie, use `clearCookie`. On Android, the call fails with `STORAGE_ERROR` if a cookie is still stored.
