# 2.x prerelease

Nitro Cookies 2.x는 Nitro 1.0 alpha 빌드에서 동작하며, NitroUI 앱용 패키지를 추가로 제공합니다.
2.x는 prerelease이며 npm `next` dist-tag로 배포합니다. 이 사이트의 다른 페이지는 1.3.0을 기준으로 설명합니다.

## 패키지와 버전

| 패키지                                   | 호스트                          | Nitro runtime                                                                | 최소 플랫폼                     |
| ---------------------------------------- | ------------------------------- | ---------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 이상          | `react-native-nitro-modules`, `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                         | iOS 16, Android API 26          |
| `react-native-nitro-cookies` (1.x)       | React Native                    | `react-native-nitro-modules` `>=0.35.0 <1.0.0`                               | iOS, tvOS, Android API 24       |

표에 적힌 Nitro 버전을 정확히 사용하세요. 다른 Nitro alpha 빌드에서는 테스트하지 않았습니다.
NitroUI 릴리스마다 Nitro 버전을 하나로 고정하므로 두 패키지의 Nitro 버전이 다릅니다.

### 확인한 버전

| 패키지         | 호스트              | iOS                                 | Android                                      |
| -------------- | ------------------- | ----------------------------------- | -------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: 동작. CocoaPods: 지원하지 않음 | [추가 설정](#react-native-0-89-android) 필요 |
| `react-native` | React Native 0.88.2 | SPM: 동작. CocoaPods: 지원하지 않음 | 동작                                         |
| `nitro-ui`     | NitroUI 0.8.0       | 동작                                | 동작                                         |

tvOS는 react-native-tvos 0.89.0-0 시뮬레이터에서 확인했습니다. 이 버전의 `npx react-native spm`은 iOS용 Maven group에서 파일을 찾기 때문에 미리 빌드된 tvOS 파일을 내려받지 못합니다. 테스트에서는 `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH`, `RN_DEPS_TARBALL_PATH`로 파일을 직접 지정했습니다. SPM 설정은 `IPHONEOS_DEPLOYMENT_TARGET`만 읽으므로 `TVOS_DEPLOYMENT_TARGET`과 함께 16.0으로 설정하세요.

두 2.x 패키지는 같은 버전 번호로 함께 배포하며, API는 1.3.0과 같습니다.

## 1.x와의 관계

1.x 패키지 `react-native-nitro-cookies`는 계속 안정 버전이며 `latest` dist-tag를 유지합니다.
2.x는 패키지 이름이 다르므로 설치해도 1.x가 실수로 바뀌지 않습니다.
앱이 `react-native-nitro-modules` 0.x나 CocoaPods를 사용한다면 1.x를 계속 사용하세요.

## React Native 앱에 설치

```sh
npm install @nitro-cookies/react-native@next react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 nitro-core@1.0.0-nightly.145.g8bde43445887
```

iOS 모듈은 CocoaPods가 아니라 Swift Package Manager(SPM)로 빌드합니다. iOS 16 이상이 필요하고, 앱의 모든 네이티브 의존성에 `Package.swift`가 있어야 합니다.

1. 앱의 iOS deployment target을 16.0 이상으로 올리세요. SPM 설정이 이 값을 복사하므로 먼저 바꿔야 합니다.
2. 앱 디렉터리에서 Swift package를 연결하세요.

```sh
# CocoaPods를 쓰는 앱:
npx react-native spm add --deintegrate
# 이미 SPM을 쓰는 앱(React Native 0.89 새 앱의 기본값):
npx react-native spm update
```

이어서 native 앱을 다시 빌드하세요.

1.x에서 옮길 때는 패키지와 Nitro runtime을 바꾸고, import 경로를 `react-native-nitro-cookies`에서 `@nitro-cookies/react-native`로 바꾸세요. 그리고 iOS deployment target을 16.0 이상으로 올린 뒤 두 native 앱을 다시 빌드하세요.

### React Native 0.89 Android

2.x 프리릴리스를 React Native 0.89의 Android에서 쓸 때만 필요한 임시 설정입니다. 현재 Nitro v1 nightly는 React Native 0.89에 필요한 C++ 플래그를 설정하지 않아 `react-native-nitro-modules` 빌드가 `'folly/folly-config.h' file not found`로 실패합니다. 앱의 `android/build.gradle` 끝에 다음 코드를 추가하세요.

```groovy
// Remove this block when a react-native-nitro-modules release sets these flags itself.
subprojects { subproject ->
    if (subproject.name == "react-native-nitro-modules") {
        subproject.plugins.withId("com.android.library") {
            subproject.android.defaultConfig.externalNativeBuild.cmake.cppFlags(
                "-DRN_SERIALIZABLE_STATE",
                "-DFOLLY_NO_CONFIG=1",
                "-DFOLLY_HAVE_CLOCK_GETTIME=1",
                "-DFOLLY_USE_LIBCPP=1",
                "-DFOLLY_CFG_NO_COROUTINES=1",
                "-DFOLLY_MOBILE=1",
                "-DFOLLY_HAVE_RECVMMSG=1",
                "-DFOLLY_HAVE_PTHREAD=1",
                "-DFOLLY_HAVE_XSI_STRERROR_R=1"
            )
        }
    }
}
```

이 설정 없이 쓰려면 React Native 0.88을 사용하세요(0.88.2에서 확인). iOS와 1.x에는 필요 없습니다. Expo에서는 이 설정을 확인하지 않았습니다.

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
