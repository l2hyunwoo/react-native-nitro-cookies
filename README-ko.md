<img src="https://l2hyunwoo.github.io/react-native-nitro-cookies/nitro-cookies.png" width="144" alt="Nitro Cookies" />

# Nitro Cookies

[Nitro Modules](https://nitro.margelo.com/)로 만든 React Native용 HTTP cookie 관리 라이브러리입니다.

[문서](https://l2hyunwoo.github.io/react-native-nitro-cookies/ko/) · [English](./README.md) · [API reference](https://l2hyunwoo.github.io/react-native-nitro-cookies/ko/reference/) · [릴리스](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases)

- Nitro Modules를 통해 native cookie store를 사용합니다.
- 동기 API와 비동기 API를 모두 제공합니다.
- Cookie 작업에 TypeScript 타입을 제공합니다.
- React Native 앱과 NitroUI 앱에서 같은 API를 사용합니다.

> [!NOTE]
> 이 브랜치는 **2.x prerelease**입니다. `next` dist-tag로 배포하며 Nitro 1.0 alpha 빌드에서 동작합니다.
> 안정 버전인 1.x 패키지 `react-native-nitro-cookies`는 `main` 브랜치에서 관리하며, [문서 사이트](https://l2hyunwoo.github.io/react-native-nitro-cookies/ko/)는 1.x를 기준으로 설명합니다.

## 패키지와 버전

| 패키지                                   | 호스트                          | Nitro runtime                                                                | 최소 플랫폼                     |
| ---------------------------------------- | ------------------------------- | ---------------------------------------------------------------------------- | ------------------------------- |
| `@nitro-cookies/react-native@next` (2.x) | React Native 0.88 이상          | `react-native-nitro-modules`, `nitro-core` `1.0.0-nightly.145.g8bde43445887` | iOS 16, tvOS 16, Android API 24 |
| `@nitro-cookies/nitro-ui@next` (2.x)     | NitroUI (`nitro-ui-core` 0.8.x) | `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`                         | iOS 16, Android API 26          |
| `react-native-nitro-cookies` (1.x)       | React Native                    | `react-native-nitro-modules` `>=0.35.0 <1.0.0`                               | iOS, tvOS, Android API 24       |

표에 적힌 Nitro 버전을 정확히 사용하세요. 다른 Nitro alpha 빌드에서는 테스트하지 않았습니다.
NitroUI 릴리스마다 Nitro 버전을 하나로 고정하므로 두 패키지의 Nitro 버전이 다릅니다.

### 확인한 버전

| 패키지         | 호스트              | iOS                                 | Android                                     |
| -------------- | ------------------- | ----------------------------------- | ------------------------------------------- |
| `react-native` | React Native 0.89.1 | SPM: 동작. CocoaPods: 지원하지 않음 | [추가 설정](#react-native-089-android) 필요 |
| `react-native` | React Native 0.88.2 | SPM: 동작. CocoaPods: 지원하지 않음 | 동작                                        |
| `nitro-ui`     | NitroUI 0.8.0       | 동작                                | 동작                                        |

tvOS는 react-native-tvos 0.89.0-0 시뮬레이터에서 확인했습니다. 이 버전의 `npx react-native spm`은 iOS용 Maven group에서 파일을 찾기 때문에 미리 빌드된 tvOS 파일을 내려받지 못합니다. 테스트에서는 `RN_CORE_TARBALL_PATH`, `RN_HEADERS_TARBALL_PATH`, `RN_DEPS_TARBALL_PATH`로 파일을 직접 지정했습니다. SPM 설정은 `IPHONEOS_DEPLOYMENT_TARGET`만 읽으므로 `TVOS_DEPLOYMENT_TARGET`과 함께 16.0으로 설정하세요.

두 2.x 패키지는 같은 버전 번호로 함께 배포하며, API는 1.3과 같습니다.

## React Native에 설치

패키지와 Nitro runtime을 함께 설치하세요.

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

두 플랫폼 모두 native 앱을 다시 빌드해서 실행해야 합니다. Metro reload만으로는 native 모듈이 설치되지 않습니다.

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

### 1.x에서 옮기기

1. `react-native-nitro-cookies`를 `@nitro-cookies/react-native`로 바꾸고, Nitro runtime을 위 표의 버전으로 바꾸세요.
2. import 경로를 `react-native-nitro-cookies`에서 `@nitro-cookies/react-native`로 바꾸세요. 메서드와 타입은 바뀌지 않습니다.
3. 위의 iOS와 Android 설정을 적용한 뒤 두 native 앱을 다시 빌드하세요.

## NitroUI에 설치

Bun으로 NitroUI 앱에 패키지를 추가하세요.

```sh
bun add @nitro-cookies/nitro-ui@next
```

이 패키지의 `nitro.json`은 `bare` 환경을 선언하므로 `nitro-ui prepare`가 모듈을 연결합니다. `bun install`, `bun run ios`, `bun run android`가 이 단계를 실행합니다. 패키지를 추가한 뒤에는 native 앱을 다시 빌드하세요.

```typescript
import NitroCookies from "@nitro-cookies/nitro-ui";
```

## Android 첫 호출 지연

Android에서는 프로세스의 첫 cookie 호출이 `CookieManager`와 WebView provider를 초기화합니다. Release 빌드에서 첫 `getListSync()`는 React Native 앱에서 104 ms, NitroUI 앱에서 21 ms가 걸렸습니다. iOS의 NitroUI 앱에서 가장 느린 동기 호출은 2.3 ms였습니다.
애니메이션 중이거나 프레임 시간이 중요한 시점에는 첫 cookie 호출을 하지 마세요.

## 빠른 시작

Cookie를 저장하고 읽어 보세요.

```typescript
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com/account";

await NitroCookies.set(url, {
  name: "session",
  value: "server-issued-token",
  path: "/",
  secure: true,
});

const cookies = await NitroCookies.get(url);
```

Android에서는 `http://` URL에 `secure` cookie를 저장하는 경우처럼 CookieManager가 cookie를 거절하면 `await set()`이 `false`를 반환합니다.
인증에 사용하기 전에 결과를 확인하세요. `setSync()`는 거절된 cookie를 알려 주지 못합니다.

## 사용 전 확인할 점

- **HttpOnly:** 이 플래그는 브라우저의 `document.cookie` 접근을 막습니다. 이 native API가 React Native JavaScript에 반환하는 cookie 값은 숨기지 않습니다.
- **iOS:** 동기 메서드는 shared storage를 사용합니다. `useWebKit`을 받는 비동기 메서드는 기본 WebKit store를 선택할 수 있지만, custom store나 ephemeral WebView store는 선택할 수 없습니다. 같은 store에서 읽고 쓰세요. Cookie는 store 사이에 자동으로 복사되지 않습니다.
- **tvOS:** Cookie store 작업은 shared storage를 사용합니다. `useWebKit: true`로 WebKit을 선택하면 `WEBKIT_UNAVAILABLE`로 실패합니다.
- **Android:** Cookie storage에는 설치되고 활성화된 WebView provider가 필요합니다. 화면에 WebView가 없어도 같고, Android TV에도 적용됩니다.
- **전체 삭제:** `clearAll()`은 다른 도메인을 포함해 선택한 store 전체를 지웁니다. 로그아웃이나 정리 작업에 쓰기 전에 범위를 확인하세요.

전체 API 지원 표와 배포 요구 사항은 [플랫폼 지원](https://l2hyunwoo.github.io/react-native-nitro-cookies/ko/reference/platforms)을 참고하세요.

## 기여

작업 환경 설정과 검증 방법은 [CONTRIBUTING](./CONTRIBUTING.md)을 참고하세요. 배포된 변경 사항은 [GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases)에서 확인할 수 있습니다.

## License

[MIT](./LICENSE)
