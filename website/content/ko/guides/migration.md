---
description: "@react-native-cookies/cookies를 react-native-nitro-cookies로 바꾸고 달라지는 동작을 확인합니다."
---

# 기존 앱 마이그레이션

Nitro Cookies는 `@react-native-cookies/cookies`와 유사한 async 쿠키 API를 제공합니다.
Import를 바꾼 뒤 앱이 사용하는 cookie store와 플랫폼별 동작을 확인하세요.

## Native dependency 교체

[설치 가이드](../start/installation)에 따라 두 패키지를 설치하세요. 기존 native 쿠키 패키지를 제거한 뒤 앱을 다시 빌드하세요.

```diff
- import CookieManager from '@react-native-cookies/cookies';
+ import CookieManager from 'react-native-nitro-cookies';
```

Import한 객체의 이름을 유지하면 호출부의 수정 범위를 줄일 수 있습니다. 다만 기존 패키지와 모든 동작이 같다고 가정하지 마세요.

## 바꿀 호출 찾기 {#find-the-calls-to-change}

앱 폴더에서 실행하세요. 파일을 읽기만 합니다.

```sh
npx react-native-nitro-cookies check
```

다음 항목의 파일, 줄, 고칠 방법을 알려 줍니다.

| 규칙 | 이유 |
| --- | --- |
| `old-import` | 파일이 아직 이전 패키지를 불러옵니다. |
| `write-result` | Android에서 `setSync`, `setManySync`, `setFromResponseSync`가 `true`를 반환해도 CookieManager가 쿠키를 거부했을 수 있습니다. `setFromResponseSync`는 입력이 잘못되면 `false`를 반환할 수 있습니다. 저장 결과는 비동기 메서드로 확인하세요. `info`는 결과를 다른 코드에 넘긴다는 뜻이므로 호출한 쪽을 확인하세요. |
| `no-flush` | Sync 메서드로 쿠키를 쓰거나 지우는데 앱에 `flush()` 호출이 없습니다. Android에서는 async 메서드만 변경 내용을 디스크에 저장한 뒤 끝납니다. |
| `calls-not-visible` | 변수에 다른 값을 대입하거나 다른 함수에서 값을 대입합니다(`info`). 호출 시점에 변수가 무엇을 가리키는지 확인하세요. |

도구에서 쓰려면 `--json`을 붙이세요. 종료 코드는 오류가 있으면 1, 검사를 끝내지 못하면 2입니다. 앱이 자체 모듈에서 내보낸 cookie manager는 따라가지 않고, 폴더 안의 `build`, `dist`, 심볼릭 링크는 열지 않습니다.

## 마이그레이션 전 확인할 점

| 앱에서 가정한 동작                                  | 확인할 내용                                                                               |
| --------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| 같은 이름의 쿠키는 하나뿐이다                       | 같은 이름의 쿠키를 모두 다뤄야 한다면 list API를 사용하세요.                         |
| 조회 결과로 원래 scope를 알 수 있다                 | Android의 URL 조회로는 알 수 없습니다. 저장할 때 scope를 보관하세요.                      |
| Native 쿠키와 WebView 쿠키는 같은 store를 사용한다  | 필요한 호출에서 iOS WebKit cookie store를 명시하세요.                                     |
| 모든 Android 기기에서 cookie store를 사용할 수 있다 | WebView provider가 정상적으로 동작하지 않는 기기에서도 앱이 오류를 처리하도록 구현하세요. |
| 이름으로 삭제하면 원하는 쿠키 하나만 지운다         | `clearByName`은 이름이 같은 쿠키를 모두 삭제합니다. 하나만 삭제하려면 `clearCookie`를 사용하세요. |
| 모든 플랫폼에서 모든 메서드를 지원한다              | `getAll`, WebKit, 디스크 저장, session cookie의 동작을 확인하세요.                        |

## 업데이트 후 로그아웃 코드 확인

`clearByName`은 URL의 `get` 결과에 나오는 같은 이름의 쿠키를 모두 삭제합니다. 이전 버전은 하나만 삭제했고, Android에서는 path나 domain이 다르면 삭제하지 못했습니다.
여러 subdomain이 함께 쓰는 상위 domain의 쿠키도 삭제될 수 있습니다. 쿠키 하나만 삭제하려면 [clearCookie](../reference/deletion#clearcookie)를 사용하세요.

## 필요한 호출에만 sync 메서드 적용

Sync 메서드는 Promise를 반환하지 않으며 iOS WebKit cookie store에 접근할 수 없습니다.
WebKit 접근이나 플랫폼이 작업을 수락했는지 확인해야 하는 곳에서는 async 호출을 유지하세요.
Sync 메서드를 제공한다는 이유만으로 모든 async 호출을 바꿀 필요는 없습니다.

지원할 플랫폼에서 인증, 로그아웃, WebView 페이지 이동, 디스크 저장이 의도대로 동작하는지 검증하세요.
Error normalization 규칙은 [Errors](../reference/errors)에서 확인하세요.

## 업데이트 후 저장 코드 확인

이전 버전은 실패한 저장을 성공으로 알리는 경우가 있었습니다.

- **잘못된 `expires`:** `PARSE_ERROR`로 실패합니다. 이전 버전은 대개 이 값을 무시하고 session cookie로 저장했습니다. 시간대를 포함한 ISO 8601 날짜와 시각을 전달하거나 `expires`를 생략하세요.
- **Android에서 거절된 쿠키:** `set`, `setMany`, `setFromResponse`가 `false`로 resolve됩니다. 1.3.9까지는 쿠키가 거절돼도 `true`를 반환했습니다. 이 변경은 아직 출시되지 않았습니다. 결과를 확인하고, `secure` 쿠키에는 `https://` URL을 사용하세요.
- **Android의 디스크 저장:** Async 저장·삭제 메서드는 변경을 디스크에 저장한 뒤 resolve되므로 호출마다 시간이 더 걸립니다. 쿠키가 여러 개면 `setMany` 한 번으로 저장하세요. Sync 메서드 뒤에는 `flush()`를 호출하세요.
- **응답 쿠키:** `setFromResponse`와 `setFromResponseSync`는 저장하지 않은 쿠키가 있으면 `false`를 반환합니다. Android에서 CookieManager가 거절한 쿠키는 `setFromResponse`만 알려 줍니다. 쿠키를 한 줄에 하나씩 넣으세요. 빈 줄과 공백이나 탭만 있는 줄은 무시합니다. 공백과 탭을 제외하고 줄 구분자에 속하지 않는 CR만 남는 줄은 건너뛰고 `false`를 반환합니다. 나머지 줄은 저장 전에 검사합니다. 첫 `;` 앞에 `name=`이 없는 줄이 있거나 검사 대상 중 두 번째 줄부터 `Max-Age=` 같은 쿠키 속성으로 시작하는 줄이 있으면 아무것도 저장하지 않습니다.
