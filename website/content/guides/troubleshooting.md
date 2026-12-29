---
description: "Find out why a cookie is missing, a write seems lost, or the native module does not load."
---

# Troubleshoot cookies

Find your symptom below. The [platform table](../reference/platforms) shows which methods work on each platform.

## Import fails before a method runs

The native module is created when you import Nitro Cookies. If it is missing from the app, the import itself can fail, and the error does not have one of the library's [error codes](../reference/errors).

1. Install both Nitro Cookies and a compatible version of Nitro Modules.
2. On iOS and tvOS, install the pods. Then rebuild and launch the native app.
3. With Expo, use a development build that contains both native packages. Expo Go cannot load this module.
4. In Jest, mock the native runtime before you import Nitro Cookies. See the repository's [testing instructions](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/CONTRIBUTING.md).

Reloading Metro does not add a native module. See [installation](../start/installation).

## An example method is missing

Your installed version may be older than these docs. Compare it with the [release history](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases).
The list methods, `clearCookie`, and the error codes are available from 1.3.0. If you use an earlier version, [upgrade](../start/installation#choose-the-documentation-version) and rebuild the native app.

## Android reports WEBVIEW_UNAVAILABLE

On Android, cookies are stored by the WebView provider, even if your app shows no WebView.
Check that the device has a provider, that it is enabled, and that it is not being updated.
Catch `WEBVIEW_UNAVAILABLE` and tell the user that cookies cannot be stored.

Some Android TV devices have no provider, and you cannot store cookies on them. See [errors](../reference/errors) for the error codes.

## A write succeeds but the next read is empty

On Android through 1.3.9, read the cookie back because even a rejected write returns `true`. In the development version, check the result of `await set()`. It is `false` if CookieManager rejects the cookie.
`setSync` and `setManySync` cannot tell you about a rejected cookie. Use the asynchronous methods, or read the cookie after the write.

Also check these points:

- The URL starts with `http://` or `https://` and has the right host and path. Secure cookies need HTTPS.
- On iOS, you read from the store that you wrote to. In the asynchronous methods that accept it, `useWebKit` selects the default WebKit store.
- `setFromResponse` always writes to the shared store on iOS and tvOS. It cannot write to the WebKit store.
- The WebView does not use an ephemeral (private) store, because this library cannot reach one. See [which store a WebView uses](./webviews#integration-boundaries).

If the cookie is in `get` but not in the request header on iOS or tvOS, check its path, expiration, and `secure` setting, and the [dot at the start of its domain](../concepts/storage#leading-dot). `get` returns the domain without the dot, so use `getList` to see it.

`httpOnly` does not hide a cookie from this library. It only stops JavaScript in a web page from reading it through `document.cookie`.

See [write cookies](../reference/writing) and [stores and scope](../concepts/storage).

## A dictionary hides a cookie or deletion leaves one behind

`get` returns an object keyed by name, so only one cookie with each name is visible. Use `getList` to see all of them.
On Android, a list has only names and values. It cannot tell you the domain, path, or flags, so keep the values that you used to store the cookie.

On Android, `clearByName` deletes only the cookies that the exact URL receives. Use a URL with the path of the cookie, and HTTPS for Secure cookies.
On iOS, use the store that contains the cookie. To delete only one of several cookies, use `clearCookie` with the name, domain, and path that it was stored with.
See [delete one cookie](./scoped-deletion).

## A manual request sends unexpected cookies

Build the header with `getCookieHeader`, and pass the exact URL of the request, including its path.
Do not join the values from `get` or `getList`. On iOS and tvOS, they can contain cookies that the request must not send.
Build the header again when the URL changes. Your HTTP client can also add cookies or follow redirects by itself, so check its settings too.
See [send request headers](./request-headers).

## Report a reproducible problem

Include the versions of this library (or the source commit), React Native, and Nitro, the OS and device, the form of the URL, the store that you chose, and the method that failed.
On Android, also include the state of the WebView provider. Use an example cookie, and remove authentication tokens from the logs.
Open an issue with a minimal reproduction on [GitHub Issues](https://github.com/l2hyunwoo/react-native-nitro-cookies/issues).
