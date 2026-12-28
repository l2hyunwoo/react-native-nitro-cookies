# 설치

Nitro Cookies 2.x는 Nitro 1.0 alpha 빌드에서 동작하는 사전 배포 버전입니다. npm에서 `next` 태그를 붙여 설치하세요. React Native 앱과 NitroUI 앱은 서로 다른 패키지를 씁니다.

## 패키지와 버전 {#packages-and-versions}

| 패키지                                   | 앱                              | Nitro 버전                                                                   | 최소 플랫폼                     |
| ---------------------------------------- | ------------------------------- | ---------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 이상          | `react-native-nitro-modules`, `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                         | iOS 16, Android API 26          |

표에 적힌 Nitro 버전을 정확히 쓰세요. 다른 Nitro alpha 빌드에서는 확인하지 않았습니다.
NitroUI는 릴리스마다 특정한 Nitro 버전 하나가 필요해서 두 패키지의 Nitro 버전이 다릅니다. 두 패키지는 언제나 같은 버전 번호로 함께 배포합니다.

Android에서는 앱에 WebView 화면이 없더라도 기기에 Android System WebView 같은 WebView provider가 정상적으로 동작하고 있어야 합니다.

앱이 CocoaPods를 계속 써야 하거나 `react-native-nitro-modules` 0.x를 쓴다면 1.x를 계속 쓰세요.

## React Native 앱에 설치 {#install-in-a-react-native-app}

```sh
npm install @nitro-cookies/react-native@next \
  react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 \
  nitro-core@1.0.0-nightly.145.g8bde43445887
```

### iOS {#ios}

iOS 모듈은 CocoaPods가 아니라 Swift Package Manager(SPM)로 빌드합니다. 앱이 쓰는 모든 네이티브 의존성에 `Package.swift`가 있어야 합니다.

1. 앱의 iOS deployment target을 16.0 이상으로 올리세요. SPM 설정이 이 값을 복사하므로 먼저 바꿔야 합니다.
2. 앱 폴더에서 Swift 패키지를 연결하세요.

```sh
# CocoaPods를 쓰는 앱:
npx react-native spm add --deintegrate
# 이미 SPM을 쓰는 앱(React Native 0.89 새 앱의 기본값):
npx react-native spm update
```

### Android {#android}

React Native 0.88에서는 모듈이 자동으로 연결되므로(autolinking) 따로 바꿀 것이 없습니다. React Native 0.89를 쓴다면 다음 단계를 따르세요.

### React Native 0.89 Android {#react-native-0-89-on-android}

2.x 사전 배포 버전을 React Native 0.89의 Android에서 쓸 때만 필요한 임시 설정입니다. 지금의 Nitro v1 nightly는 React Native 0.89에 필요한 C++ 플래그를 설정하지 않아서 `react-native-nitro-modules`를 빌드하다가 `'folly/folly-config.h' file not found`로 실패합니다. 앱의 `android/build.gradle` 끝에 다음 코드를 추가하세요.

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

이 설정 없이 쓰려면 React Native 0.88을 쓰세요(0.88.2에서 확인했습니다). iOS와 1.x에는 필요 없습니다.

### Expo {#expo}

2.x는 Expo에서 확인하지 않았습니다. Expo Go에는 이 네이티브 모듈이 없어서 동작하지 않습니다.

### 다시 빌드하고 확인하기 {#rebuild-and-check}

네이티브 앱을 다시 빌드하고 실행하세요. 네이티브 모듈은 앱을 빌드할 때 들어가므로 Metro에서 새로 고치기만 해서는 쓸 수 없습니다.

이제 [첫 쿠키를 저장하고 읽어](./first-cookie) 라이브러리가 동작하는지 확인하세요. 실패하면 [문제 해결](../guides/troubleshooting)을 참고하세요.

## NitroUI 앱에 설치 {#install-in-a-nitroui-app}

```sh
bun add @nitro-cookies/nitro-ui@next
```

모듈은 `nitro-ui prepare`가 연결합니다. `bun install`, `bun run ios`, `bun run android`를 실행하면 이 단계도 함께 실행됩니다. 패키지를 추가한 뒤에는 네이티브 앱을 다시 빌드하세요.

```ts
import NitroCookies from "@nitro-cookies/nitro-ui";
```

이 문서의 예제는 `@nitro-cookies/react-native`를 import합니다. NitroUI 앱에서는 import 경로만 바꾸세요.

## 1.x에서 업그레이드 {#upgrade-from-1-x}

정식 버전은 여전히 1.x 패키지인 `react-native-nitro-cookies`입니다. 앱이 `react-native-nitro-modules` 0.x나 CocoaPods를 쓴다면 1.x를 계속 쓰세요.

1. `react-native-nitro-cookies`를 `@nitro-cookies/react-native`로 바꾸고, 위에 적힌 버전의 Nitro를 설치하세요.
2. import 경로를 `react-native-nitro-cookies`에서 `@nitro-cookies/react-native`로 바꾸세요. 메서드와 타입은 1.3.8과 같습니다.
3. iOS deployment target을 16.0 이상으로 올리고, 위의 iOS와 Android 단계를 마친 뒤 두 네이티브 앱을 다시 빌드하세요.

## 확인한 버전 {#tested-versions}

| 패키지         | 앱                  | iOS                                 | Android                                         |
| -------------- | ------------------- | ----------------------------------- | ----------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: 동작. CocoaPods: 지원하지 않음 | [추가 설정](#react-native-0-89-on-android) 필요 |
| `react-native` | React Native 0.88.2 | SPM: 동작. CocoaPods: 지원하지 않음 | 동작                                            |
| `nitro-ui`     | NitroUI 0.8.0       | 동작                                | 동작                                            |

### tvOS {#tvos}

tvOS는 react-native-tvos 0.89.0-0과 시뮬레이터에서 확인했습니다. 이 버전의 `npx react-native spm`은 미리 빌드된 tvOS 파일을 iOS용 Maven group에서 찾기 때문에 내려받지 못합니다. 확인할 때는 `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH`, `RN_DEPS_TARBALL_PATH`에 파일 경로를 직접 지정했습니다.
SPM 설정은 `IPHONEOS_DEPLOYMENT_TARGET`만 읽으므로 이 값과 `TVOS_DEPLOYMENT_TARGET`을 모두 16.0으로 설정하세요.

## Android 첫 호출 지연 {#android-first-call-latency}

Android에서는 앱을 켠 뒤 처음 쿠키 메서드를 호출할 때 `CookieManager`와 WebView provider를 시작하느라 시간이 걸립니다. 릴리스 빌드에서 첫 `getListSync()`는 React Native 앱에서 104 ms, NitroUI 앱에서 21 ms가 걸렸습니다. iOS의 NitroUI 앱에서 가장 느린 동기 호출은 2.3 ms였습니다.
애니메이션이 움직이는 중이나 지연이 눈에 띄는 순간에는 첫 호출을 하지 마세요.
