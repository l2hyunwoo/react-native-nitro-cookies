---
"@nitro-cookies/react-native": minor
---

Android async writes and deletions now save the change to disk before the Promise resolves. Earlier versions could lose a login or bring back a deleted cookie if the app process ended within about 30 seconds. Each call now waits for the disk, so write many cookies with `setMany`. Sync methods do not wait: call `flush()` after them.
