---
description: "react-native-nitro-cookies의 작업 23개 가운데 필요한 메서드를 찾습니다."
---

# API 개요

23개 메서드는 모두 기본으로 export하는 `NitroCookies` 객체에 있습니다. 이 레퍼런스에 적힌 형태는 모두 이 객체의 메서드입니다.

```ts
import NitroCookies, {
  CookieErrorCode,
  type Cookie,
  type CookieIdentifier,
  type Cookies,
  type CookieError,
} from "react-native-nitro-cookies";
```

## 작업별 메서드

| 작업                                | 메서드                                                                               | 문서                                    |
| ----------------------------------- | ------------------------------------------------------------------------------------ | --------------------------------------- |
| 저장된 쿠키 읽기                    | `getSync`, `get`, `getListSync`, `getList`, `getAll`, `getAllList`                   | [쿠키 조회](./reading)                  |
| 쿠키 저장                           | `setSync`, `set`, `setManySync`, `setMany`, `setFromResponseSync`, `setFromResponse` | [쿠키 저장](./writing)                  |
| 헤더 만들기, 응답 쿠키 받기         | `getCookieHeaderSync`, `getCookieHeader`, `getFromResponse`, `getFromResponseList`   | [Cookie 헤더와 응답 쿠키](./requests)   |
| 쿠키 삭제                           | `clearCookieSync`, `clearCookie`, `clearByNameSync`, `clearByName`, `clearAll`       | [쿠키 삭제](./deletion)                 |
| 디스크에 저장하기, 세션 쿠키 삭제   | `flush`, `removeSessionCookies`                                                      | [세션 쿠키와 디스크 저장](./lifecycle)  |

## 공통 규칙

- URL을 받는 메서드에는 전체 HTTP(S) URL을 넘기세요.
- `useWebKit`은 생략할 수 있는 boolean 인자이며 옵션 객체가 아닙니다. 기본값은 `false`이고, 이때 [기본 저장소](../concepts/storage#cookie-store-선택)를 씁니다.
- 이름이 `Sync`로 끝나는 메서드는 기본 저장소를 쓰고 결과를 바로 반환합니다. 나머지는 Promise를 반환하며, 완료됐을 때 어디까지 끝난 것인지는 플랫폼과 메서드에 따라 다릅니다.
- `get`, `getAll`, `getFromResponse`는 쿠키 이름을 키로 쓰는 객체를 반환합니다. 목록 메서드는 이름이 같은 쿠키도 모두 반환합니다.
- 메서드가 실패하면 오류의 `code`에 문자열 오류 코드가 들어 있습니다. 코드마다 어떻게 처리할지는 [오류](./errors)에 있습니다.

목록 메서드와 `clearCookie`, 오류 코드는 **1.3.0부터 쓸 수 있습니다**. 그 전 버전에서 올리는 방법은 [설치](../start/installation#문서-버전-확인)에 있습니다.

데이터의 형태는 [타입](./types)에서, 플랫폼마다 쓸 수 있는 메서드는 [플랫폼 지원](./platforms)에서 확인하세요.

## AI 도구에서 문서 읽기

[llms.txt](../llms.txt)에는 주제별 Markdown 문서의 목록이 있고, [llms-full.txt](../llms-full.txt)에는 한국어 문서 전체가 한 파일에 들어 있습니다.
두 파일의 내용은 이 사이트와 같습니다.
