# 설치

Nitro Cookies와 Nitro runtime을 설치한 뒤 native 앱을 다시 빌드하세요.
Nitro Cookies 2.x는 Nitro 1.0 alpha 빌드에서 동작하며, React Native 앱과 NitroUI 앱에 서로 다른 패키지를 제공합니다. 아직 prerelease이며 npm `next` dist-tag로 배포합니다.

## 패키지와 버전 {#packages-and-versions}

| 패키지                                   | 호스트                          | Nitro runtime                                                                | 최소 플랫폼                     |
| ---------------------------------------- | ------------------------------- | ---------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 이상          | `react-native-nitro-modules`, `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                         | iOS 16, Android API 26          |

표에 적힌 Nitro 버전을 정확히 사용하세요. 다른 Nitro alpha 빌드에서는 테스트하지 않았습니다.
NitroUI 릴리스마다 Nitro 버전을 하나로 고정하므로 두 패키지의 Nitro 버전이 다릅니다.

### 확인한 버전 {#tested-versions}

| 패키지         | 호스트              | iOS                                 | Android                                      |
| -------------- | ------------------- | ----------------------------------- | -------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: 동작. CocoaPods: 지원하지 않음 | [추가 설정](#react-native-0-89-on-android) 필요 |
| `react-native` | React Native 0.88.2 | SPM: 동작. CocoaPods: 지원하지 않음 | 동작                                         |
| `nitro-ui`     | NitroUI 0.8.0       | 동작                                | 동작                                         |

tvOS는 react-native-tvos 0.89.0-0 시뮬레이터에서 확인했습니다. 이 버전의 `npx react-native spm`은 iOS용 Maven group에서 파일을 찾기 때문에 미리 빌드된 tvOS 파일을 내려받지 못합니다. 테스트에서는 `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH`, `RN_DEPS_TARBALL_PATH`로 파일을 직접 지정했습니다. SPM 설정은 `IPHONEOS_DEPLOYMENT_TARGET`만 읽으므로 `TVOS_DEPLOYMENT_TARGET`과 함께 16.0으로 설정하세요.

두 2.x 패키지는 같은 버전 번호로 함께 배포합니다.

## React Native 앱에 설치 {#install-in-a-react-native-app}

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

이어서 native 앱을 다시 빌드하고 실행하세요. Metro reload로는 native module이 설치되지 않습니다.

### React Native 0.89 Android {#react-native-0-89-on-android}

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

이 설정 없이 쓰려면 React Native 0.88을 사용하세요(0.88.2에서 확인). iOS와 1.x에는 필요 없습니다.

## NitroUI 앱에 설치 {#install-in-a-nitroui-app}

```sh
bun add @nitro-cookies/nitro-ui@next
```

이 패키지의 `nitro.json`은 `bare` 환경을 선언하므로 `nitro-ui prepare`가 모듈을 연결합니다. `bun install`, `bun run ios`, `bun run android`가 이 단계를 실행합니다. 패키지를 추가한 뒤에는 native 앱을 다시 빌드하세요.

```ts
import NitroCookies from "@nitro-cookies/nitro-ui";
```

이 문서의 예제는 `@nitro-cookies/react-native`를 import합니다. NitroUI 앱에서는 import 경로만 바꾸세요.

## 1.x에서 업그레이드 {#upgrade-from-1-x}

1.x 패키지 `react-native-nitro-cookies`는 계속 안정 버전입니다. 앱이 `react-native-nitro-modules` 0.x나 CocoaPods를 사용한다면 1.x를 계속 사용하세요.

1. `react-native-nitro-cookies`를 `@nitro-cookies/react-native`로 바꾸고, Nitro runtime을 위의 버전으로 바꾸세요.
2. import 경로를 `react-native-nitro-cookies`에서 `@nitro-cookies/react-native`로 바꾸세요. 메서드와 타입은 1.3.0과 같습니다.
3. iOS deployment target을 16.0 이상으로 올리고, 위의 iOS·Android 설정을 마친 뒤 두 native 앱을 다시 빌드하세요.

## 코딩 에이전트 {#coding-agents}

2.0.0-next.5 다음 버전부터 `check` 명령과 설치한 버전에 맞는 [스킬](https://agentskills.io)이 들어 있습니다. 라이브러리를 쓸 때와 쓰지 말아야 할 때, 자주 하는 실수, 옮기는 방법을 담았습니다. 에이전트는 `node_modules` 안을 찾아보지 않으므로 프로젝트에 연결하세요.

```sh
npx skills sync
```

모든 의존 패키지의 스킬을 `.agents/skills`에 연결합니다. 쓰기 전에 내용을 확인하세요. 패키지를 추가하면 다시 실행하세요.

## Expo

2.x는 Expo에서 테스트하지 않았습니다. Expo Go에는 이 native module이 포함되어 있지 않습니다.

## Android 첫 호출 지연 {#android-first-call-latency}

Android에서는 프로세스의 첫 cookie 호출이 `CookieManager`와 WebView provider를 초기화합니다. Release 빌드에서 첫 `getListSync()`는 React Native 앱에서 104 ms, NitroUI 앱에서 21 ms가 걸렸습니다. iOS의 NitroUI 앱에서 가장 느린 동기 호출은 2.3 ms였습니다.
애니메이션 중이거나 프레임 시간이 중요한 시점에는 첫 cookie 호출을 하지 마세요.

설치를 마쳤다면 [첫 쿠키를 저장하고 조회](./first-cookie)해 보세요. 설치나 쿠키 작업이 실패하면 [트러블슈팅](../guides/troubleshooting)을 참고하세요.
