# 플랫폼 지원

Nitro Cookies 2.x는 iOS, Android, tvOS의 React Native 앱과 iOS, Android의 NitroUI 앱에서 쓸 수 있습니다.

- Android와 Android TV에서는 기기에 정상적으로 동작하는 WebView provider가 있어야 합니다.
- 웹과 Expo Go에서는 쓸 수 없습니다. 2.x는 Expo에서 확인하지 않았습니다.

## 최소 버전 {#minimum-versions}

- **React Native 앱**: iOS 16, tvOS 16, Android API 24 이상이어야 하고 React Native 0.88 이상이 필요합니다.
- **NitroUI 앱**: iOS 16, Android API 26 이상이어야 합니다.
- **Nitro**: 패키지마다 [설치 문서](../start/installation#packages-and-versions)에 적힌 버전을 정확히 써야 합니다.

## 플랫폼별 지원 기능

| 기능                                     | iOS                                      | tvOS                           | Android / Android TV                       |
| ---------------------------------------- | ---------------------------------------- | ------------------------------ | ------------------------------------------ |
| 기본 저장소에서 읽기, 쓰기, 헤더, 삭제   | 공유 저장소                              | 공유 저장소                    | CookieManager. WebView provider 필요       |
| `useWebKit: true`                        | WebKit의 기본 저장소. 비동기 메서드만    | `WEBKIT_UNAVAILABLE`로 실패    | 효과 없음                                  |
| 목록 메서드                              | 저장된 필드 모두                         | 저장된 필드 모두               | 이름과 값만                                |
| `getAll`, `getAllList`                   | 지원                                     | 기본 저장소만 지원             | `PLATFORM_UNSUPPORTED`로 실패              |
| `clearCookie`                            | 저장된 쿠키 중 맞는 것을 삭제            | 저장된 쿠키 중 맞는 것을 삭제  | 넘겨받은 domain과 path의 쿠키를 만료시킴   |
| `getFromResponse`, `getFromResponseList` | 네이티브 네트워크 요청                   | 네이티브 네트워크 요청         | 네이티브 네트워크 요청                     |
| `flush`                                  | 아무 일도 하지 않음                      | 아무 일도 하지 않음            | 쿠키를 디스크에 저장                       |
| `removeSessionCookies`                   | 삭제하지 않고 `false` 반환               | 삭제하지 않고 `false` 반환     | 세션 쿠키 삭제                             |

## 테스트한 버전 {#repository-configurations}

라이브러리는 아래 버전으로 테스트합니다. 모든 React Native 버전에서 동작한다고 약속할 수는 없습니다. 앱을 직접 빌드해 실행한 버전은 [설치](../start/installation#tested-versions)에 있습니다.

| 프로젝트                | React Native                 | Nitro Modules | 추가 설정                                            |
| ----------------------- | ---------------------------- | ------------- | ---------------------------------------------------- |
| iOS / Android 예제 앱   | `0.89.1`                     | `1.0.0-nightly.145.g8bde43445887`      | `react-native-webview 13.16.1`. Android 앱 minSdk 24 |
| iOS / tvOS 네이티브 테스트 | `0.89.1`의 JSI 소스       | `1.0.0-nightly.145.g8bde43445887`      | XCTest                                               |
| Android 네이티브 테스트 | 예제 앱과 같음               | `1.0.0-nightly.145.g8bde43445887`      | API 35 휴대폰 에뮬레이터, `google_apis`, x86_64      |

WebView provider가 없는 경우도 테스트하지만 휴대폰 에뮬레이터에서만 합니다. Android TV 시스템 이미지에서는 확인하지 않았습니다.

## 쿠키가 조회되지 않을 때

1. 두 패키지를 설치한 뒤 네이티브 앱을 다시 빌드했는지 확인하세요.
2. 전체 URL, HTTPS, domain, 요청 path를 확인하세요.
3. iOS에서는 저장한 곳에서 읽으세요.
4. Android에서는 WebView provider가 설치되어 있고 켜져 있는지 확인하세요.
5. 이름이 같은 쿠키가 여러 개라면 `getList`로 읽으세요. Android에서는 쿠키를 저장할 때 쓴 domain과 path를 보관하세요.

WebView가 없는 Android TV 기기에서는 쿠키를 저장할 수 없습니다. 이런 기기에서는 `WEBVIEW_UNAVAILABLE`을 처리하세요.

증상별로 확인할 것은 [문제 해결](../guides/troubleshooting)에, 플랫폼마다 다른 점은 [쿠키 저장소와 범위](../concepts/storage)에, 오류 코드는 [오류](./errors)에 있습니다.
