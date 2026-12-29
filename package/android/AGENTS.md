<!-- Parent: ../AGENTS.md -->

# android

Android uses `android.webkit.CookieManager` for cookie storage. `useWebKit` is accepted and ignored.
A missing, disabled, or updating WebView provider can produce `WEBVIEW_UNAVAILABLE`, including on Android TV.
Error handling does not provide another storage backend.

| Path | Purpose |
| --- | --- |
| `src/main/java/com/margelo/nitro/nitrocookies/NitroCookies.kt` | Native methods and header/identifier validation |
| `src/main/java/com/margelo/nitro/nitrocookies/NitroCookiesPackage.kt` | Loads `libnitrocookies` through System.loadLibrary |
| `src/main/cpp/cpp-adapter.cpp` | JNI_OnLoad initializes fbjni and calls generated registerAllNatives() |
| `build.gradle` | Gradle dependencies and native build configuration |
| `gradle.properties` | Library SDK defaults; minSdk currently 24 |
| `CMakeLists.txt` | JNI adapter and generated Nitrogen linking |

## Implementation contracts

`NitroCookies` extends the generated `HybridNitroCookiesSpec`. Do not edit `../nitrogen/generated/`.
Keep the AGP 9 compatibility condition in `build.gradle`; check its reason before changing it.

- `getList*` preserves duplicate names but exposes only name/value pairs. Original domain, path, flags, and expiry are unavailable.
- Legacy `get*` synthesizes the URL host and `/` path. These are not stored scope metadata.
- Sync writes submit cookies without acceptance callbacks. Async writes wait for every callback and resolve to false if CookieManager rejects a cookie.
- `set*` and `setMany*` validate every structured cookie before the first write; `setFromResponse*` does not parse `Expires`. Invalid `expires` text fails with `PARSE_ERROR`.
- `setFromResponse*` reads one cookie per line and returns false if a cookie is not stored. Empty lines and lines with only spaces or tabs are ignored. Lines with only stray CRs and optional spaces or tabs are skipped and make the result false. For the remaining lines, a missing name or a cookie attribute at the start of a later line rejects the entire input before individual cookies are filtered.
- `__Host-` cookies get no default Domain; Chromium rejects them with one.
- `clearByName*` expires the name in every domain and path that reaches the URL, then reads the cookies again. It fails with `STORAGE_ERROR` if the name is still visible.
- `clearCookieSync` submits expiration without acknowledgment. `clearCookie` awaits write acceptance and rejects rejected writes. Retain the original identity.
- `awaitOnMainThread` starts callback operations through `Handler(Looper.getMainLooper())` and bridges them to a coroutine.
- Async writes and deletions run in `saved`, which calls `flush()` off the main thread before the Promise resolves. Sync methods do not flush.
- `getAll` and `getAllList` reject with `PLATFORM_UNSUPPORTED`. `flush()` calls CookieManager.flush().

## Validation

Native tests live in `../../example/android/app/src/androidTest/java/com/margelo/nitro/nitrocookies/`.
`CookieScopeTest.kt` covers duplicate names, unknown metadata, scoped deletion, and invalid selectors.
`WebViewUnavailableTest.kt` covers missing-provider errors. Root CI runs these on an API 35 phone image; this is not Android TV emulator coverage.

After root dependency installation and `yarn nitrogen`, run from `../../example/android` with a connected test device:

```sh
./gradlew :app:connectedDebugAndroidTest -Pandroid.testInstrumentationRunnerArguments.class=com.margelo.nitro.nitrocookies.CookieScopeTest
```

Choose `reactNativeArchitectures` for the device when needed. Provider-unavailable tests change provider state; inspect their setup before running them.
Use `ANDROID_SERIAL='<serial>' yarn example harness:android` from the root for the app harness.
