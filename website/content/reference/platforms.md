# Platform support

Nitro Cookies 2.x works in React Native apps on iOS, Android, and tvOS, and in NitroUI apps on iOS and Android.

- On Android and Android TV, the device needs a working WebView provider.
- It does not work on the web or in Expo Go. We have not tested 2.x with Expo.

## Minimum versions

- **React Native apps**: iOS 16, tvOS 16, or Android API 24, with React Native 0.88 or later.
- **NitroUI apps**: iOS 16 or Android API 26.
- **Nitro**: the exact version that the [installation guide](../start/installation#packages-and-versions) lists for each package.

## Availability

| Capability                                   | iOS                                | tvOS                        | Android / Android TV                          |
| -------------------------------------------- | ---------------------------------- | --------------------------- | --------------------------------------------- |
| Read, write, headers, and deletion in the default store | Shared store            | Shared store                | CookieManager. Needs a WebView provider       |
| `useWebKit: true`                            | Default WebKit store. Asynchronous methods only | Fails with `WEBKIT_UNAVAILABLE` | No effect                    |
| List methods                                 | All stored fields                  | All stored fields           | Name and value only                           |
| `getAll`, `getAllList`                       | Supported                          | Supported, default store only | Fails with `PLATFORM_UNSUPPORTED`           |
| `clearCookie`                                | Deletes the stored cookie that matches | Deletes the stored cookie that matches | Expires the cookie with the domain and path that you pass |
| `getFromResponse`, `getFromResponseList`     | Native network request             | Native network request      | Native network request                        |
| `flush`                                      | Does nothing                       | Does nothing                | Saves the cookies to disk                     |
| `removeSessionCookies`                       | Deletes nothing, returns `false`   | Deletes nothing, returns `false` | Deletes session cookies                  |

## Tested versions {#repository-configurations}

We test the library with the versions below. We cannot promise that it works with every React Native version. [Installation](../start/installation#tested-versions) lists the apps that we built and ran.

| Project                 | React Native                 | Nitro Modules | Other configuration                                   |
| ----------------------- | ---------------------------- | ------------- | ----------------------------------------------------- |
| iOS / Android example   | `0.89.1`                     | `1.0.0-nightly.145.g8bde43445887`      | `react-native-webview 13.16.1`; Android app minSdk 24 |
| iOS / tvOS native tests | JSI sources of `0.89.1`      | `1.0.0-nightly.145.g8bde43445887`      | XCTest                                                |
| Android native tests    | Same as the example          | `1.0.0-nightly.145.g8bde43445887`      | API 35 phone emulator, `google_apis`, x86_64          |

The Android tests also cover a missing WebView provider, but on a phone emulator. We have not tested an Android TV system image.

## Diagnose a missing cookie

1. Rebuild the native app after you install both packages.
2. Check the full URL, HTTPS, the domain, and the path of the request.
3. On iOS, read from the store that you wrote to.
4. On Android, check that a WebView provider is installed and enabled.
5. If several cookies share a name, use `getList`. On Android, keep the domain and path that you used to store each cookie.

On an Android TV device without WebView, you cannot store cookies. Handle `WEBVIEW_UNAVAILABLE` there.

[Troubleshooting](../guides/troubleshooting) goes through each symptom. [Stores and scope](../concepts/storage) explains how the platforms differ, and [errors](./errors) lists the error codes.
