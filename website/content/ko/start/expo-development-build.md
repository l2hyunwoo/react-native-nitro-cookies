---
description: "개발 빌드를 만들어 Expo 앱에서 react-native-nitro-cookies를 씁니다. Expo Go에는 이 모듈이 없습니다."
---

# Expo 개발 빌드 {#expo-development-build}

Expo Go에는 Nitro Cookies와 `react-native-nitro-modules`가 없고, JavaScript 패키지를 설치해도 추가되지 않습니다. 두 네이티브 모듈을 넣어 직접 빌드한 앱인 개발 빌드(development build)를 쓰세요.

## 이미 있는 앱에 설치하기 {#add-it-to-an-existing-app}

Expo 앱에 두 패키지를 설치하세요.

```sh
npm install react-native-nitro-cookies react-native-nitro-modules
```

**iOS에는 CocoaPods가 필요합니다.** 앱 설정의 `ios.useCocoaPods`가 `false`라면 `true`로 바꾸세요. SDK 59에서 `create-expo-app`으로 만든 새 프로젝트에는 `false`로 적혀 있습니다.

```json
{
  "expo": {
    "ios": {
      "useCocoaPods": true
    }
  }
}
```

설정을 바꿨고 앱에 `ios/` 폴더가 있다면 그 폴더를 다시 만드세요.

```sh
npx expo prebuild --clean --platform ios
```

`--clean`은 `ios/`를 지우고 다시 만들기 때문에 그 안에서 직접 고친 내용이 사라집니다. 먼저 app config나 config plugin으로 옮기세요.

이제 사용할 플랫폼으로 빌드하세요.

```sh
npx expo run:ios
# Or:
npx expo run:android
```

패키지가 자동으로 연결되므로(autolinking) config plugin이나 수동 등록은 필요 없습니다. `ios/`나 `android/` 폴더가 없으면 명령이 알아서 만듭니다.

아래부터는 버전을 고정한 작은 앱을 새로 만들어 쿠키가 동작하는지 확인하는 방법입니다.

## 앱 만들기 {#앱-생성}

Expo SDK 56, React Native 0.85.3, Nitro Modules 0.35.9를 씁니다. 언제 만들어도 같은 구성이 되도록 버전을 고정했으므로 최신 버전은 아닙니다.

Node.js 20.19 이상과 플랫폼별 빌드 도구가 필요합니다.

- iOS: macOS, Xcode 26.4 이상, CocoaPods
- Android: Android SDK, 에뮬레이터나 기기, 호환되는 JDK. 확인할 때는 JDK 17을 썼습니다.

도구를 설치하는 방법은 [Expo 환경 설정](https://docs.expo.dev/get-started/set-up-your-environment/)에 있습니다.

```sh
npx create-expo@4.0.4 cookie-check \
  --template expo-template-blank-typescript@56.0.37 --yes --no-install
cd cookie-check
npm install
npx expo install expo-dev-client@56.0.27
npm install --save-exact react-native-nitro-cookies@1.4.0 \
  react-native-nitro-modules@0.35.9
```

의존성 버전이 바뀌지 않도록 생성된 lockfile을 보관하세요.

## 네이티브 프로젝트 생성과 빌드 {#native-프로젝트-생성과-빌드}

네이티브 템플릿의 버전도 고정하려면 템플릿을 내려받아 네이티브 프로젝트를 만드세요.

```sh
curl -fsSL https://registry.npmjs.org/expo-template-bare-minimum/-/expo-template-bare-minimum-56.0.37.tgz \
  -o expo-template-bare-minimum-56.0.37.tgz
npx expo prebuild --template ./expo-template-bare-minimum-56.0.37.tgz
```

iOS 시뮬레이터나 Android 에뮬레이터를 켜고 사용할 플랫폼으로 빌드하세요.

```sh
npx expo run:ios
# Or:
npx expo run:android
```

이 명령은 앱을 빌드하고 설치한 뒤 실행합니다. 기기를 고르려면 `--device`를 붙이세요. 실제 iPhone에서 실행하려면 `app.json`에 고유한 `ios.bundleIdentifier`를 적고 Expo의 서명 절차도 따라야 합니다.

## 쿠키가 동작하는지 확인하기 {#native-cookie-접근-확인}

버튼의 async 함수에서 아래 함수를 호출하세요. 반환된 문구를 화면에 보여 주고, 오류가 나면 그 오류를 보여 주세요.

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

이전에 저장한 쿠키 때문에 검사가 통과하는 일이 없도록 실행할 때마다 새 값을 씁니다.

이 예제에서 사용하는 1.3.9의 Android용 `set()`은 CookieManager의 응답을 기다리지 않습니다. 따라서 `await set()` 바로 다음에 읽으면 비어 있을 수 있습니다. 그래서 이 함수는 최대 2초 동안 다시 읽어 봅니다. `flush()`를 호출해도 `set()`이 저장을 기다리게 되지는 않습니다.

`PASS`가 나오면 네이티브 모듈을 불러왔고 기본 저장소가 동작한다는 뜻입니다. 이 함수는 요청을 보내지 않으므로 WebView나 HTTP 클라이언트가 쿠키를 받는지는 확인하지 않습니다.

이 앱에는 WebView 화면이 없지만 Android에는 정상적으로 동작하는 WebView provider가 있어야 합니다.

## 개발 이어가기

개발 빌드를 설치한 뒤에는 다음 명령으로 Metro를 시작하세요.

```sh
npx expo start --dev-client
```

JavaScript만 바꿨다면 앱을 새로 고치면 됩니다. 네이티브 의존성이나 네이티브 설정을 바꿨다면 Metro를 다시 시작하는 것으로는 부족하므로 네이티브 프로젝트를 다시 만들고 빌드하세요.

```sh
npx expo prebuild --clean --template ./expo-template-bare-minimum-56.0.37.tgz
npx expo run:ios
# Or:
npx expo run:android
```

`--clean`은 `ios/`와 `android/`를 지우고 다시 만들기 때문에 그 안에서 직접 고친 내용이 사라집니다. 먼저 app config나 config plugin으로 옮기세요.

## 로컬 소스 변경 사항 테스트

라이브러리 자체를 고쳤다면 내려받은 저장소에서 패키지 파일로 묶으세요. 그 파일을 Expo 앱에 설치한 다음 네이티브 프로젝트를 만듭니다.

```sh
# Repository root:
corepack enable
yarn install --immutable
yarn package prepare
yarn package pack --out /tmp/react-native-nitro-cookies-source.tgz

# Expo app directory:
npm install /tmp/react-native-nitro-cookies-source.tgz
```

`prepare`는 JavaScript, 타입, Nitro 바인딩을 빌드하고 `pack`은 패키지에 문서도 넣습니다.
이때 `npm install react-native-nitro-cookies`를 실행하면 npm에 배포된 버전이 설치되므로 쓰지 마세요.
다시 고쳐서 묶을 때마다 새 파일 이름을 쓰고, 앱에 다시 설치한 뒤 빌드하세요.

## 확인한 구성 {#검증한-구성}

1.3.0을 배포하기 직전의 소스 빌드와 Expo `56.0.23`, React Native `0.85.3`, Nitro Modules `0.35.9`, `expo-dev-client` `56.0.27`로 위 검사를 실행했습니다. iOS 26.5의 iPhone 17 Pro 시뮬레이터와 Android 15(API 35) 에뮬레이터에서 통과했습니다. Android 빌드에는 JDK 17을 썼습니다.

다른 SDK 버전과 EAS 빌드, WebView나 HTTP 클라이언트와 쿠키를 공유하는 동작은 확인하지 않았습니다.

## 참고 자료

- [Expo 개발 빌드](https://docs.expo.dev/develop/development-builds/introduction/)
- [Expo SDK와 React Native 버전](https://docs.expo.dev/versions/latest/)
- [네이티브 프로젝트 생성과 clean 동작](https://docs.expo.dev/workflow/continuous-native-generation/)
- [Expo CLI의 개발 빌드 실행 대상](https://docs.expo.dev/more/expo-cli/#launch-target)
