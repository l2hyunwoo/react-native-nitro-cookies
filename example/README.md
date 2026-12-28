# Nitro Cookies example and test app

This app uses the local library in `../packages/react-native/`.
`metro.config.js` resolves `@nitro-cookies/react-native` to `packages/react-native/src/index.ts`.
`react-native.config.js` points native autolinking at the same package.
JavaScript changes use Fast Refresh. Native changes require an app rebuild.

The playground in `src/App.tsx` has top tabs for Read, Write, Delete, Lifecycle, Errors, and WebView.
Each tab has its own content. Inputs scroll independently; the run button and native result remain visible.
It uses the local source; the documented API is available in 1.3.0. It does not prove that Apple stores synchronize automatically.

## Explore the API

The API lab exposes all 23 public methods through Read, Write, Delete, and Lifecycle groups.
The Errors group deliberately sends invalid inputs. Results show the return value or the normalized error code, message, context, and cause.
Cookie values stay on screen and are not written to console logs by the playground.
Use test cookies and domains; all-domain reads can show unrelated stored cookies.

Choose an HTTP(S) URL and a store before running an operation.
On iOS, the WebKit switch affects supported async methods. Sync, response parsing, network, and lifecycle methods have no WebKit selector.
Shared and WebKit stores are separate. Android uses CookieManager and requires a usable WebView provider.
The TV playground disables its embedded WebView; tvOS API operations use shared storage.

To compare list queries with dictionaries and scoped deletion:

1. Keep the default URL `https://example.com/account` and cookie name `nitro_demo`.
2. In Write, run `setMany`. It writes the same name at `/` and `/account`, with values `root` and `account`.
3. In Read, run `getList`, then `get`. The list preserves both names; the dictionary keeps one entry per name.
4. In Delete, run `clearCookie` with the form domain and `/account` path.
5. Run `getList` again. The root cookie remains. Delete it separately with path `/` when finished.

On Android, async writes return `false` if CookieManager rejects a cookie. Sync writes do not report it.
Android lists expose only name/value pairs; retain the original write domain/path for deletion.
Apple URL lists match domains, while `getCookieHeader` applies request selection such as path and Secure.
The form also supports Secure, HttpOnly, and ISO 8601 expiry; HttpOnly does not hide values from native reads.
`version` is a legacy attribute without a portable effect and has no form control.

`setFromResponse` methods parse the separate Set-Cookie input locally; they do not make a request.
`getFromResponse` methods make a real HTTP GET to the URL. Use an endpoint that returns Set-Cookie headers to inspect response cookies.
`flush` and `removeSessionCookies` have Android behavior; Apple resolves without those effects.
Cross-domain deletion operations require confirmation before they run.

In Errors, `invalidURL`, `domainMismatch`, and `invalidScope` demonstrate `INVALID_URL`, `DOMAIN_MISMATCH`, and `PARSE_ERROR`.
On Android, `getAll` and `getAllList` demonstrate `PLATFORM_UNSUPPORTED`.
WebView-provider, network, and storage failures depend on the runtime; the playground does not disable providers or simulate native failures.

## Inspect a WebView

Select the WebView tab and press **Load demo page** for the bundled English page. It makes no network requests and uses `https://example.com/account` as its base URL and native cookie query URL.
Choose **Open external URL** to navigate to the form URL instead. External page content and language are controlled by that site. No page is loaded until you request it.
After navigation, press **Inspect current URL** to call `getList` for the browser's current URL and selected store.
On iOS, select WebKit to inspect the browser store.
The WebView's `sharedCookiesEnabled` setting does not guarantee that native stores synchronize.
Only HTTP(S) entry URLs are accepted. WebView load failures appear in the result panel.

The interface follows the system light/dark appearance, supports selectable output, and uses labeled controls with 44-point minimum button targets.

## Setup and run

Complete the [React Native environment setup](https://reactnative.dev/docs/set-up-your-environment).
Use the Node version in `../.nvmrc` and the repository's Yarn release.
Install workspace dependencies and generate bridges from the repository root:

```sh
yarn install --immutable
yarn nitrogen
```

For iOS, set up the Swift packages from the root. The example builds iOS through Swift Package Manager, not CocoaPods:

```sh
yarn example spm --yes
```

For Android, a Yarn patch in `../.yarn/patches/` adds the C++ flags that `react-native-nitro-modules` needs on React Native 0.89. Yarn applies it during installation. Published packages do not include it; apps follow [the Android step in the README](../README.md#react-native-089-on-android).

Start Metro in one terminal from the repository root:

```sh
yarn example start
```

Build and run in another terminal from the root. Choose an available device interactively:

```sh
yarn example ios --list-devices
# Or, for Android:
yarn example android --list-devices
```

For a specific iOS simulator, use `yarn example ios --simulator "SIMULATOR_NAME"` or `--udid UDID`.
Use `yarn example android --device DEVICE_NAME` for a specific Android target.
Run `yarn example ios --help` or `yarn example android --help` for the installed CLI's options.

For build-only checks, run `yarn example build:ios` or `yarn example build:android` from the root.
The Android build script targets `arm64-v8a`; use the instrumentation commands below for the CI emulator's `x86_64` architecture.
Open `ios/NitroCookiesExample.xcodeproj` in Xcode after the Swift package setup, or open `android/` in Android Studio.
These paths are relative to `example/`.

## Playground checks

From the repository root, run:

```sh
yarn example typecheck
yarn example test --runInBand
```

CI runs these checks alongside the library checks.
Playground tests use mocked library methods. They check batch scope, deletion identity, store forwarding, error propagation, and destructive-action metadata.
They do not replace simulator/emulator execution or the native tests below.

## JavaScript wrapper tests

From the repository root, run:

```sh
yarn test --runInBand
```

These Jest tests mock the native HybridObject. They check wrapper arguments, defaults, return values, and error normalization.
They do not exercise native cookie storage. See [the Jest mock example](../CONTRIBUTING.md#testing-an-app-with-jest) for app tests.

## On-device harness

The harness runs `src/__tests__/**/*.harness.ts` inside the app.
Name the device for each run. The harness stops with instructions if you do not.
For Android, use the serial of a running emulator or a connected device (`adb devices`).
For iOS, use the name and iOS version of an existing simulator (`xcrun simctl list devices available`).

From the repository root, run:

```sh
ANDROID_SERIAL='<serial>' yarn example harness:android
# Or:
SIM_DEVICE='<simulator-name>' SIM_OS='<ios-version>' yarn example harness:ios
```

The harness covers sync/async calls, advanced operations, lifecycle behavior, and normalized errors.
`cookies-tv-unavailable.evidence.ts` is outside the harness test pattern and does not run through these commands.
Use the native tests below for tvOS coverage.

## Android instrumentation

After root dependency installation and Nitrogen generation, start an emulator or connect a device.
Run these commands from `example/android/`:

```sh
./gradlew :app:connectedDebugAndroidTest \
  -PreactNativeArchitectures=x86_64 \
  -Pandroid.testInstrumentationRunnerArguments.class=com.margelo.nitro.nitrocookies.WebViewUnavailableTest \
  --no-daemon --console=plain
./gradlew :app:connectedDebugAndroidTest \
  -PreactNativeArchitectures=x86_64 \
  -Pandroid.testInstrumentationRunnerArguments.notClass=com.margelo.nitro.nitrocookies.WebViewUnavailableTest \
  --no-daemon --console=plain
```

Use the target device's architecture instead of `x86_64` when needed.
`WebViewUnavailableTest` requires API 28 or later and disables WebView only inside its test process.
The other tests need an available provider, so they run in a separate instrumentation invocation.
`CookieScopeTest` checks duplicate names and scoped deletion.
`CookieOperationsTest` checks that the sync and async operations behave the same.
`CookiePersistenceTest` checks that changes survive the end of the app process. It needs several processes, so install the debug app and its test APK, then run `example/android/test-persistence.sh` from the repository root.
The test sources are under `android/app/src/androidTest/java/com/margelo/nitro/nitrocookies/`.

CI runs these tests on an API 35 `google_apis` phone emulator.
This checks WebView-unavailable behavior and cookie scope; it is not a test on an Android TV system image.
Record the actual TV device or image and its WebView provider when testing Android TV behavior.

## Apple native tests

After root dependency installation and Nitrogen generation, run from the repository root:

```sh
bash .github/fixtures/apple/test.sh ios '<simulator-udid>'
bash .github/fixtures/apple/test.sh tvos '<simulator-udid>'
```

Pass the UDID of an existing simulator (`xcrun simctl list devices available`). Only CI selects a simulator by itself.
It builds the library and Nitro Modules through their own `Package.swift`, with only the JSI sources from React Native, and runs XCTest in a small host app.
It fails when a test fails, is skipped, or when no test runs. Results are saved in `build/apple/<platform>/TestResults.xcresult`.

The tests in `.github/fixtures/apple/Tests/` run on both platforms. WebKit store tests run only on iOS, and WebKit rejection tests only on tvOS.
They call the Swift implementation directly. They do not check JavaScript calls or a React Native app.

For validation requirements and release procedures, see [CONTRIBUTING.md](../CONTRIBUTING.md).
