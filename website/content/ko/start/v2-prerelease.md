# 2.x prerelease

Nitro Cookies 2.x는 Nitro 1.0 alpha 빌드에서 동작하며, NitroUI 앱용 패키지를 추가로 제공합니다.
2.x는 prerelease이며 npm `next` dist-tag로 배포합니다. 이 사이트의 다른 페이지는 1.3.0을 기준으로 설명합니다.

## 패키지와 버전

| 패키지                                   | 호스트                          | Nitro runtime                                                                      | 최소 플랫폼                     |
| ---------------------------------------- | ------------------------------- | ---------------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 이상          | `react-native-nitro-modules`, `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.3.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                               | iOS 16, Android API 26          |
| `react-native-nitro-cookies` (1.x)       | React Native                    | `react-native-nitro-modules` `>=0.35.0 <1.0.0`                                     | iOS, tvOS, Android API 24       |

표에 적힌 Nitro 버전을 정확히 사용하세요. 다른 Nitro alpha 빌드에서는 테스트하지 않았습니다.
두 2.x 패키지는 같은 버전 번호로 함께 배포하며, API는 1.3.0과 같습니다.

## 1.x와의 관계

1.x 패키지 `react-native-nitro-cookies`는 계속 안정 버전이며 `latest` dist-tag를 유지합니다.
2.x는 패키지 이름이 다르므로 설치해도 1.x가 실수로 바뀌지 않습니다.
앱이 `react-native-nitro-modules` 0.x나 CocoaPods를 사용한다면 1.x를 계속 사용하세요.

## React Native 앱에 설치

```sh
npm install @nitro-cookies/react-native@next react-native-nitro-modules@1.0.0-alpha.nightly.137.gd4793c40b8b8 nitro-core@1.0.0-alpha.nightly.137.gd4793c40b8b8
```

iOS 모듈은 CocoaPods가 아니라 Swift Package Manager로 빌드하며 iOS 16 이상이 필요합니다.
앱 디렉터리에서 Swift package를 연결한 뒤 native 앱을 다시 빌드하세요.

```sh
npx react-native spm
```

1.x에서 옮길 때는 패키지와 Nitro runtime을 바꾸고, import 경로를 `react-native-nitro-cookies`에서 `@nitro-cookies/react-native`로 바꾸세요. 그리고 iOS deployment target을 16.0 이상으로 올린 뒤 두 native 앱을 다시 빌드하세요.

## NitroUI 앱에 설치

```sh
bun add @nitro-cookies/nitro-ui@next
```

이 패키지의 `nitro.json`은 `bare` 환경을 선언하므로 `nitro-ui prepare`가 모듈을 연결합니다. `bun install`, `bun run ios`, `bun run android`가 이 단계를 실행합니다. 패키지를 추가한 뒤에는 native 앱을 다시 빌드하세요.

```ts
import NitroCookies from "@nitro-cookies/nitro-ui";
```

## Android 첫 호출 지연

Android에서는 프로세스의 첫 cookie 호출이 `CookieManager`와 WebView provider를 초기화합니다. Release 빌드에서 첫 `getListSync()`는 React Native 앱에서 104 ms, NitroUI 앱에서 21 ms가 걸렸습니다. iOS의 NitroUI 앱에서 가장 느린 동기 호출은 2.3 ms였습니다.
애니메이션 중이거나 프레임 시간이 중요한 시점에는 첫 cookie 호출을 하지 마세요.
