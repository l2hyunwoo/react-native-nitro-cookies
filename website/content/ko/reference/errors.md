---
description: "Nitro Cookies가 던지는 오류 코드와 각각의 복구 방법입니다."
---

# 오류 {#errors}

**1.3.0부터 적용됩니다.** 23개 메서드 중 하나가 실패하면 문자열 `code`가 들어 있는 `Error`를 받습니다. 동기 메서드는 이 오류를 던지고, 비동기 메서드는 이 오류로 Promise가 거부됩니다.
`code`는 패키지가 export하는 `CookieErrorCode` 값과 비교하세요.

```ts
import NitroCookies, { CookieErrorCode } from "react-native-nitro-cookies";

try {
  await NitroCookies.get("https://example.com");
} catch (error) {
  if (error instanceof Error && "code" in error) {
    if (error.code === CookieErrorCode.WEBVIEW_UNAVAILABLE) {
      // 쿠키를 저장할 수 없다고 사용자에게 알려 주세요.
    }
  }
}
```

## 오류 코드별 대응

| 코드                   | 의미                                                                  | 할 일                                                                  |
| ---------------------- | --------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| `INVALID_URL`          | URL이 잘못됐거나 `http://`나 `https://`가 없습니다.                   | 전체 HTTP(S) URL을 넘기세요.                                           |
| `DOMAIN_MISMATCH`      | 쿠키나 삭제할 쿠키의 domain이 URL과 맞지 않습니다.                    | 호스트와, 쿠키를 저장할 때 쓴 domain을 확인하세요.                     |
| `PLATFORM_UNSUPPORTED` | 이 플랫폼에는 없는 메서드입니다.                                      | [플랫폼 지원](./platforms)을 확인하고 이 플랫폼에서는 호출하지 마세요. |
| `WEBKIT_UNAVAILABLE`   | tvOS처럼 WebKit 저장소를 쓸 수 없는 곳입니다.                         | 공유 저장소로 해도 되는 일이면 공유 저장소를 쓰세요.                   |
| `WEBKIT_TIMEOUT`       | iOS의 WebKit 저장소가 15초 안에 응답하지 않았습니다. 1.3.4부터 있습니다. 메인 스레드가 막히거나 앱이 일시 정지된 시간은 세지 않습니다. | 다시 시도하세요. 저장이나 삭제가 됐는지는 알 수 없습니다.           |
| `WEBVIEW_UNAVAILABLE`  | Android에서 WebView provider가 제공하는 쿠키 저장소를 시작하지 못했습니다. | Provider의 상태를 확인하고, 쿠키를 저장할 수 없는 경우를 처리하세요. |
| `PARSE_ERROR`          | 쿠키 필드나 삭제할 쿠키를 가리키는 값이 올바르지 않습니다. `setFromResponse`와 `setFromResponseSync`는 이 코드를 쓰지 않으며, 읽을 수 없는 쿠키를 저장하지 않으면 `false`를 반환합니다. | 입력과 필수 필드를 확인하세요. |
| `NETWORK_ERROR`        | `getFromResponse`나 `getFromResponseList`가 응답을 받지 못했거나 알 수 없는 이유로 실패했습니다. | URL과 네트워크 연결을 확인하세요.           |
| `STORAGE_ERROR`        | 저장소에서 실패했거나, 다른 메서드가 알 수 없는 이유로 실패했습니다.  | `cause`를 보고 어떤 쿠키가 저장돼 있는지 확인하세요.                   |

WebView provider가 없을 때 Nitro Cookies가 WebView를 설치하거나 다른 곳에 대신 저장하지는 않습니다.

## 오류에 포함되는 정보

오류에는 원래 오류의 메시지와, 있다면 stack이 그대로 들어 있습니다. 원래 오류 자체는 `cause`에 있습니다.
`url`은 메서드에 넘긴 URL입니다. 쿠키 하나를 저장하거나 삭제할 때는 `cookieName`에 그 이름이 들어 있습니다.
라이브러리가 쿠키 값을 오류에 추가하지는 않습니다. 다만 원래 메시지나 URL에 앱의 데이터가 들어 있을 수 있으니 로그에 남기기 전에 확인하세요.

원래 오류의 `code`가 이미 빈 문자열이 아닌 문자열이면 그 코드를 그대로 둡니다. 그래서 표에 없는 값이 `code`에 들어 있을 수도 있습니다.

## 초기화 실패

네이티브 모듈은 패키지를 import할 때 만들어집니다. 이때 난 오류에는 위의 오류 코드가 붙지 않습니다.
네이티브 모듈을 찾을 수 없다면 먼저 [설치](../start/installation) 상태를 확인하고 앱을 다시 빌드하세요.
