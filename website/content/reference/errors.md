---
description: "The error codes that Nitro Cookies throws, and how to recover from each one."
---

# Errors

**Since 1.3.0.** When one of the 23 methods fails, it gives you an `Error` with a string `code`. Synchronous methods throw it, and asynchronous methods reject with it.
Compare `code` with the exported `CookieErrorCode` values.

```ts
import NitroCookies, { CookieErrorCode } from "react-native-nitro-cookies";

try {
  await NitroCookies.get("https://example.com");
} catch (error) {
  if (error instanceof Error && "code" in error) {
    if (error.code === CookieErrorCode.WEBVIEW_UNAVAILABLE) {
      // Tell the user that cookies cannot be stored.
    }
  }
}
```

## Codes and recovery

| Code                   | Meaning                                                             | What to do                                                                      |
| ---------------------- | ------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| `INVALID_URL`          | The URL is invalid or has no `http://` or `https://`.               | Pass a complete HTTP(S) URL.                                                    |
| `DOMAIN_MISMATCH`      | The domain of the cookie or identifier does not match the URL.      | Check the host and the domain that the cookie was stored with.                  |
| `PLATFORM_UNSUPPORTED` | This platform does not have the method.                             | Check [platform support](./platforms) and do not call the method there.         |
| `WEBKIT_UNAVAILABLE`   | The WebKit store is not available, for example on tvOS.             | Use the shared store if it fits your case.                                      |
| `WEBKIT_TIMEOUT`       | The iOS WebKit store did not answer within 15 seconds. Since 1.3.4. Time in which the main thread is blocked or the app is suspended does not count. | Try again. The write or deletion may or may not have happened.                  |
| `WEBVIEW_UNAVAILABLE`  | Android could not start its cookie store, which the WebView provider supplies. | Check the provider, and handle the case where cookies cannot be stored. |
| `PARSE_ERROR`          | A cookie field or a deletion identifier is not valid. `setFromResponse` and `setFromResponseSync` do not use this code: they return `false` if they do not store a cookie that they cannot read. | Check the input and required fields. |
| `NETWORK_ERROR`        | `getFromResponse` or `getFromResponseList` could not get the response, or failed for an unknown reason. | Check the URL and the connection. |
| `STORAGE_ERROR`        | The store failed, or another method failed for an unknown reason.   | Look at `cause` and check which cookies are stored.                             |

If the WebView provider is missing, Nitro Cookies does not install one or store cookies elsewhere.

## Preserved details

The error keeps the message of the original error and, if there is one, its stack. `cause` contains the original error itself.
`url` is the URL that you passed. When you set or clear a single cookie, `cookieName` is its name.
The library does not add cookie values to the error. The original message and the URL can still contain data from your app, so check them before you log them.

If the original error already has a `code` that is a non-empty string, that code stays, so `code` can also be a value that is not in the table.

## Initialization failures

The native module is created when you import the package. An error at that point does not have these codes.
If the native module cannot be found, check the [installation](../start/installation) and rebuild the app first.
