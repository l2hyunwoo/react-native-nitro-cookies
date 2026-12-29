---
description: "react-native-nitro-cookies의 Cookie, Cookies, CookieIdentifier, CookieError 타입입니다."
---

# 타입 {#types}

타입은 패키지 루트에서 import하세요. 쿠키를 읽을 때는 생략할 수 있는 필드가 빠져 있을 수 있습니다.

## Cookie

```ts
interface Cookie {
  name: string;
  value: string;
  path?: string;
  domain?: string;
  version?: string;
  expires?: string;
  secure?: boolean;
  httpOnly?: boolean;
}
```

| 필드            | 설명                                                                                                                                                        |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `name`, `value` | 쿠키를 저장할 때 꼭 필요합니다.                                                                                                                       |
| `path`          | 저장할 때 기본값은 `/`입니다. Android가 반환하는 목록에는 없습니다.                                                                                         |
| `domain`        | 저장할 때 기본값은 URL의 호스트입니다. 단, Android에서 `__Host-`로 시작하는 이름에는 기본값이 없습니다. 하위 도메인에도 보내려면 [앞에 점을 붙이세요](../concepts/storage#leading-dot). iOS와 tvOS의 목록은 이 점을 그대로 유지합니다. Android가 반환하는 목록에는 없습니다.                                     |
| `version`       | 예전 API부터 있던 필드이며 생략할 수 있습니다. 쿠키를 저장할 때는 효과가 없습니다.                                                                 |
| `expires`       | ISO 8601 형식의 날짜와 시각입니다. `2030-01-01T00:00:00Z`처럼 초와 시간대까지 적으세요. 소수점 아래 초는 빼도 됩니다. 시간대는 `Z`이거나 `-12:59`부터 `+14:00`까지의 차이입니다. 다른 형식은 `PARSE_ERROR`로 실패합니다. 생략하거나 빈 문자열을 넘기면 세션 쿠키가 되고, 세션 쿠키가 언제까지 남는지는 저장소가 정합니다. |
| `secure`        | 쿠키를 HTTPS 요청에만 보냅니다.                                                                                                                |
| `httpOnly`      | 웹 페이지의 JavaScript가 쿠키를 읽지 못하게 합니다. 이 라이브러리로는 읽을 수 있습니다.                                                                   |

`SameSite`와 `Max-Age` 필드는 없습니다. `Set-Cookie` 헤더를 저장하면 이 속성을 어떻게 처리할지는 플랫폼이 정하고, 저장한 속성을 모두 다시 읽을 수는 없습니다.

## Cookies

```ts
type Cookies = Record<string, Cookie>;
```

키는 쿠키 이름입니다. 이름이 같은 쿠키가 여러 개면 나중에 나온 것이 앞의 것을 덮어씁니다.
모두 보려면 `getList`처럼 `Cookie[]`를 반환하는 메서드를 쓰세요.

## CookieIdentifier

**1.3.0부터 지원합니다.** `clearCookie`와 `clearCookieSync`에 넘기는 타입입니다.

```ts
interface CookieIdentifier {
  name: string;
  path: string;
  domain?: string;
}
```

`path`는 필수이며 `/`로 시작해야 합니다. `domain`을 빼면 URL 호스트의 host-only 쿠키를, 넣으면 그 domain으로 저장된 쿠키를 삭제합니다.
Android에서는 쿠키를 읽어도 domain과 path를 알 수 없으므로 저장할 때 쓴 값을 보관하세요.
`domain` 없이 저장한 쿠키를 지울 때 어떤 `domain`을 넘겨야 하는지는 [쿠키 하나만 삭제하기](../guides/scoped-deletion)에 있습니다.

## CookieError

```ts
interface CookieError extends Error {
  code: CookieErrorCode | string;
  cause?: unknown;
  url?: string;
  cookieName?: string;
}
```

`CookieError`는 클래스가 아니라 TypeScript interface라서 `instanceof CookieError`로 검사할 수 없습니다.
`cause`에는 원래 오류가 들어 있습니다. 메시지와, 있다면 stack도 원래 오류에서 가져옵니다.
`CookieErrorCode`의 값은 [오류](./errors)에서 확인하세요.
