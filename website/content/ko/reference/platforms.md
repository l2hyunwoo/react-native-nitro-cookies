# 플랫폼 지원

Nitro Cookies는 iOS, Android, tvOS의 native React Native 앱에서 사용합니다.
Android TV도 Android 구현을 사용하며, cookie store 작업에는 정상적으로 동작하는 WebView provider가 필요합니다.
웹과 Expo Go에서는 이 native module을 사용할 수 없습니다.

## 플랫폼별 지원 기능

| 기능                                     | iOS                                    | tvOS                       | Android / Android TV                   |
| ---------------------------------------- | -------------------------------------- | -------------------------- | -------------------------------------- |
| 기본 cookie store 조회·저장·header·삭제  | Shared cookie store                    | Shared cookie store        | CookieManager. WebView provider 필요   |
| `useWebKit: true`                        | 기본 WebKit cookie store. Async만 지원 | `WEBKIT_UNAVAILABLE`       | 인자 무시                              |
| List 조회                                | 저장된 metadata 포함                   | 저장된 metadata 포함       | URL list는 `name`과 `value`만 제공     |
| `getAll`, `getAllList`                   | 지원                                   | 기본 cookie store에서 지원 | `PLATFORM_UNSUPPORTED`                 |
| Scope를 지정한 삭제                      | 저장된 식별 정보로 삭제                | 저장된 식별 정보로 삭제    | 호출자가 지정한 scope에 쿠키 만료 요청 |
| `getFromResponse`, `getFromResponseList` | Native 네트워크 요청                   | Native 네트워크 요청       | Native 네트워크 요청                   |
| `flush`                                  | 아무 작업도 하지 않음                  | 아무 작업도 하지 않음      | CookieManager의 쿠키를 디스크에 저장   |
| `removeSessionCookies`                   | 삭제 없이 `false` 반환                 | 삭제 없이 `false` 반환     | 플랫폼의 삭제 callback 사용            |

React Native 앱에는 iOS 16, tvOS 16, Android API 24 이상이 필요합니다. NitroUI 앱에는 iOS 16, Android API 26 이상이 필요합니다.

## 저장소의 검증 구성 {#repository-configurations}

아래 표는 현재 예제 앱과 네이티브 테스트에 설정한 버전입니다. 모든 React Native 버전과의 호환성을 보장하지는 않습니다.
플랫폼 변경을 검토할 때는 해당 CI 실행 결과도 확인하세요.

| 프로젝트                   | React Native              | Nitro Modules                     | 추가 설정                                            |
| -------------------------- | ------------------------- | --------------------------------- | ---------------------------------------------------- |
| iOS / Android 예제 앱      | `0.89.1`                  | `1.0.0-nightly.145.g8bde43445887` | `react-native-webview 13.16.1`. Android 앱 minSdk 24 |
| iOS / tvOS 네이티브 테스트 | `0.89.1`의 JSI 소스       | `1.0.0-nightly.145.g8bde43445887` | `.github/fixtures/apple/test.sh`로 XCTest 실행       |
| Android instrumentation    | 예제 앱의 dependency 사용 | `1.0.0-nightly.145.g8bde43445887` | CI API 35, `google_apis`, x86_64                     |

Android CI는 phone 이미지를 사용합니다. WebView provider가 없는 경우의 테스트는 그 실패 경로를 확인하는 데 그치며, Android TV system image에서의 검증을 대신하지는 않습니다.
React Native 패키지에는 React Native 0.88 이상과 지정된 Nitro 버전 하나가 필요합니다. 버전은 [설치](../start/installation)와 [CI workflow](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/v2/.github/workflows/ci.yml)를 참고하세요.

## 쿠키가 조회되지 않을 때

1. 두 패키지를 설치한 뒤 native 앱을 다시 빌드했는지 확인하세요.
2. 전체 URL, HTTPS 조건, domain, 요청 path를 확인하세요.
3. iOS에서는 읽기와 저장에 같은 cookie store를 사용하세요.
4. Android에서는 WebView provider가 설치되어 있고 활성 상태인지 확인하세요.
5. 같은 이름의 쿠키가 여러 개라면 list로 조회하세요. Android에서는 저장할 때 사용한 scope를 별도로 보관하세요.

WebView가 없는 Android TV 기기에서 이 패키지를 설치해도 cookie store가 생기지는 않습니다.
`WEBVIEW_UNAVAILABLE`이 발생하면 cookie store를 사용할 수 없는 상태로 처리하세요.

플랫폼별 동작 차이는 [cookie store와 scope](../concepts/storage), 오류 처리 방법은 [Errors](./errors)에서 확인하세요.
증상별 확인 순서는 [트러블슈팅](../guides/troubleshooting)을 참고하세요.
