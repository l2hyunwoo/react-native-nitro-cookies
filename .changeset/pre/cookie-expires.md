---
"@nitro-cookies/react-native": minor
---

Reject an invalid `expires` with `PARSE_ERROR`. Earlier versions usually ignored it and stored a session cookie. ISO 8601 values without fractional seconds, such as `2030-01-01T00:00:00Z`, now work. To store a session cookie, omit `expires`.
