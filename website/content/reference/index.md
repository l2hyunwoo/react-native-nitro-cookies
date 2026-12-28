---
description: "Find the right method among the 23 operations of react-native-nitro-cookies."
---

# API overview

All 23 methods are on `NitroCookies`, the default export. The signatures in this reference describe methods of that object.

```ts
import NitroCookies, {
  CookieErrorCode,
  type Cookie,
  type CookieIdentifier,
  type Cookies,
  type CookieError,
} from "react-native-nitro-cookies";
```

## Find an operation

| Task                                    | Methods                                                                              | Reference                               |
| --------------------------------------- | ------------------------------------------------------------------------------------ | --------------------------------------- |
| Read stored cookies                     | `getSync`, `get`, `getListSync`, `getList`, `getAll`, `getAllList`                   | [Read cookies](./reading)               |
| Write cookies                           | `setSync`, `set`, `setManySync`, `setMany`, `setFromResponseSync`, `setFromResponse` | [Write cookies](./writing)              |
| Build headers or fetch response cookies | `getCookieHeaderSync`, `getCookieHeader`, `getFromResponse`, `getFromResponseList`   | [Headers and responses](./requests)     |
| Delete cookies                          | `clearCookieSync`, `clearCookie`, `clearByNameSync`, `clearByName`, `clearAll`       | [Delete cookies](./deletion)            |
| Persist or remove session cookies       | `flush`, `removeSessionCookies`                                                      | [Persistence and sessions](./lifecycle) |

## Shared conventions

- Where a method takes a URL, pass a full HTTP(S) URL.
- `useWebKit` is an optional boolean argument, not an options object. The default is `false`, which selects the [default store](../concepts/storage#choose-a-store).
- Methods whose names end in `Sync` use the default store and return the result directly. The others return a Promise. What has finished when it resolves depends on the platform and the method.
- `get`, `getAll`, and `getFromResponse` return an object keyed by cookie name. The list methods keep every cookie, including those that share a name.
- When a method fails, the error has a string `code`. See [errors](./errors) for the codes and what to do about each one.

The list methods, `clearCookie`, and the error codes are **available from 1.3.0**. To upgrade from an earlier version, see [installation](../start/installation#choose-the-documentation-version).

[Types](./types) describes the data, and [platform support](./platforms) shows which methods work on each platform.

## Documentation for AI tools

[llms.txt](../llms.txt) lists the Markdown version of each page by topic. [llms-full.txt](../llms-full.txt) contains all of the English documentation in one file.
Both files have the same content as this site.
