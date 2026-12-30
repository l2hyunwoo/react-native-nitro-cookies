---
description: "Use react-native-nitro-cookies in an Expo app with a development build. Expo Go does not include it."
---

# Expo development build

Expo Go does not contain Nitro Cookies or `react-native-nitro-modules`, and installing the JavaScript packages does not add them. Use a development build, which is your own app with these native modules inside.

## Add it to an existing app

Install both packages in your Expo app:

```sh
npm install react-native-nitro-cookies react-native-nitro-modules
```

**iOS needs CocoaPods.** If `ios.useCocoaPods` is `false` in your app config, change it to `true`. New projects made with `create-expo-app` on SDK 59 have it set to `false`.

```json
{
  "expo": {
    "ios": {
      "useCocoaPods": true
    }
  }
}
```

If you changed it and your app has an `ios/` directory, generate that directory again:

```sh
npx expo prebuild --clean --platform ios
```

`--clean` deletes `ios/` and creates it again, so your manual edits there are lost. Move them to your app config or a config plugin first.

Now build for the platform you use:

```sh
npx expo run:ios
# Or:
npx expo run:android
```

You do not need a config plugin or manual registration, because the packages use autolinking. If the `ios/` or `android/` directory does not exist, the command creates it.

The rest of this page creates a small app with fixed versions and checks that cookies work in it.

## Create the app

The app uses Expo SDK 56, React Native 0.85.3, and Nitro Modules 0.35.9. The versions are fixed so that you get the same setup each time; they are not the latest ones.

You need Node.js 20.19 or later and the native tools for your platform:

- For iOS: macOS, Xcode 26.4 or later, and CocoaPods.
- For Android: the Android SDK, an emulator or device, and a compatible JDK. We used JDK 17.

[Expo environment setup](https://docs.expo.dev/get-started/set-up-your-environment/) explains how to install these tools.

```sh
npx create-expo@4.0.4 cookie-check \
  --template expo-template-blank-typescript@56.0.37 --yes --no-install
cd cookie-check
npm install
npx expo install expo-dev-client@56.0.27
npm install --save-exact react-native-nitro-cookies@1.4.0 \
  react-native-nitro-modules@0.35.9
```

Keep the generated lockfile so that the dependency versions stay the same.

## Generate and build the native app

To fix the version of the native template too, download it and generate the native projects from it:

```sh
curl -fsSL https://registry.npmjs.org/expo-template-bare-minimum/-/expo-template-bare-minimum-56.0.37.tgz \
  -o expo-template-bare-minimum-56.0.37.tgz
npx expo prebuild --template ./expo-template-bare-minimum-56.0.37.tgz
```

Start an iOS simulator or Android emulator, then build for the platform you use:

```sh
npx expo run:ios
# Or:
npx expo run:android
```

The command builds, installs, and launches the app. Add `--device` to choose a device. For a physical iPhone, also set a unique `ios.bundleIdentifier` in `app.json` and follow Expo's signing instructions.

## Check native cookie access

Call this function from the async handler of a button. Show the returned text, or the error if it throws one.

```ts
import NitroCookies from "react-native-nitro-cookies";

async function checkCookies(): Promise<string> {
  const url = "https://expo-cookie-check.example";
  const name = "expo_development_check";
  const value = String(Date.now());

  await NitroCookies.set(url, { name, value, path: "/", secure: true });

  for (let attempt = 0; attempt < 20; attempt++) {
    const cookies = await NitroCookies.get(url);
    if (cookies[name]?.value === value) {
      return "PASS: native cookie set/get";
    }
    await new Promise<void>((resolve) => setTimeout(resolve, 100));
  }

  throw new Error("Cookie was not visible within 2 seconds");
}
```

The function uses a new value on every run. Otherwise a cookie from an earlier run could make the check pass.

On Android, `set()` in version 1.3.9 does not wait for CookieManager to accept the cookie, so a read right after `await set()` can be empty. That is why the function reads again for up to 2 seconds. Calling `flush()` does not make `set()` wait.

`PASS` means that the native module loaded and that the default store works. The function sends no request, so it does not check whether a WebView or an HTTP client gets the cookie.

Android needs a working WebView provider even though this app shows no WebView.

## Continue development

After you install the development build, start Metro with:

```sh
npx expo start --dev-client
```

If you change only JavaScript, reload the app. If you change a native dependency or the native configuration, generate the projects again and rebuild, because restarting Metro is not enough:

```sh
npx expo prebuild --clean --template ./expo-template-bare-minimum-56.0.37.tgz
npx expo run:ios
# Or:
npx expo run:android
```

`--clean` deletes `ios/` and `android/` and creates them again, so your manual edits there are lost. Move them to your app config or a config plugin first.

## Test local source changes

If you change the library itself, pack it in your checkout of the repository. Then install that file in the Expo app before you generate the native projects:

```sh
# Repository root:
corepack enable
yarn install --immutable
yarn package prepare
yarn package pack --out /tmp/react-native-nitro-cookies-source.tgz

# Expo app directory:
npm install /tmp/react-native-nitro-cookies-source.tgz
```

`prepare` builds the JavaScript, types, and Nitro bindings. `pack` also adds the documentation to the package.
Do not run `npm install react-native-nitro-cookies` for this test, because it installs the published version.
Each time you pack a new change, use a new file name, install it again, and rebuild the app.

## Verified configuration

We ran the check with a source build from shortly before the 1.3.0 release, Expo `56.0.23`, React Native `0.85.3`, Nitro Modules `0.35.9`, and `expo-dev-client` `56.0.27`. It passed on an iPhone 17 Pro simulator with iOS 26.5 and on an Android 15 (API 35) emulator. The Android build used JDK 17.

We did not test other SDK versions, EAS builds, or sharing cookies with WebViews or HTTP clients.

## References

- [Expo development builds](https://docs.expo.dev/develop/development-builds/introduction/)
- [Expo SDK and React Native versions](https://docs.expo.dev/versions/latest/)
- [Native generation and clean behavior](https://docs.expo.dev/workflow/continuous-native-generation/)
- [Expo CLI development-client target](https://docs.expo.dev/more/expo-cli/#launch-target)
