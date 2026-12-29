---
description: "구조화된 쿠키나 Set-Cookie 헤더를 쓰는 set, setMany, setFromResponse의 레퍼런스입니다."
---

# 쿠키 저장

객체로 만든 쿠키를 저장하려면 `set`을, 앱이 받은 `Set-Cookie` 헤더의 문자열을 저장하려면 `setFromResponse`를 쓰세요.
전체 HTTP(S) URL과, 그 호스트에 맞는 domain을 넘기세요. `path`를 넣지 않으면 `/`이고, `domain`을 넣지 않으면 URL의 호스트입니다. 단, Android에서 이름이 `__Host-`로 시작하는 쿠키에는 domain을 넣지 않습니다. 하위 도메인에도 쿠키를 보내려면 [domain 앞에 점을 붙이세요](../concepts/storage#leading-dot). `domain`을 넣지 않은 쿠키를 어느 호스트에 보내는지는 [플랫폼마다 다릅니다](../concepts/storage#leading-dot).

iOS와 tvOS에서 `domain` 없이 `httpOnly` 쿠키를 저장하면, 이름과 path가 같고 URL의 호스트와 하위 도메인에 함께 보내던 쿠키를 대체합니다. `setMany`나 `setManySync`를 한 번 호출해 둘을 함께 저장하면 둘 다 남습니다. 이렇게 domain이 다른 쿠키까지 대체하는 것은 `set`, `setSync`, `setMany`, `setManySync`뿐입니다. `setFromResponse`와 `setFromResponseSync`는 그러지 않습니다.

`useWebKit`의 기본값은 `false`입니다. WebKit 저장소에는 iOS에서만, `set`과 `setMany`로만 저장할 수 있습니다.

Android에서 `set`, `setMany`, `setFromResponse`는 CookieManager의 결과를 기다립니다. `http://` URL에 `secure` 쿠키를 저장할 때처럼 CookieManager가 쿠키를 거절하면 `false`로 완료되고, 함께 넘긴 나머지 쿠키는 저장됩니다. 이전 버전은 이때도 `true`로 완료됐으므로, 앱에 꼭 필요한 쿠키라면 결과를 확인하세요. 동기 메서드는 거절된 쿠키를 알려 주지 못하고 `true`를 반환합니다.

Android의 비동기 메서드는 쿠키를 디스크에 저장한 뒤에 완료됩니다. 동기 메서드는 디스크 저장을 기다리지 않으므로 이어서 [flush](./lifecycle#flush)를 호출하세요. iOS와 tvOS에서는 언제 디스크에 저장할지 시스템이 정합니다.

저장한 쿠키를 삭제하거나 다시 저장하려면 앞의 저장을 먼저 `await`하세요. iOS와 tvOS에서 `httpOnly: true` 없이 저장하면, `true`가 나와도 이름, domain, path가 같은 기존 `httpOnly` 쿠키가 그대로 남을 수 있습니다. 그 쿠키를 없애려면 [삭제](./deletion)하세요.

## 거부하는 값 {#rejected-values}

`setSync`, `set`, `setManySync`, `setMany`에 적용됩니다.

| 값                                                        | iOS, tvOS                                                  | Android                                     |
| --------------------------------------------------------- | ---------------------------------------------------------- | ------------------------------------------- |
| `name`, `value`, `path`에 `;`가 있음                      | `httpOnly`가 `true`이면 `PARSE_ERROR`                      | `PARSE_ERROR`                               |
| `name`, `value`, `path`에 제어 문자가 있음                | NUL이면 `PARSE_ERROR`                                      | 탭이 아닌 제어 문자이면 `PARSE_ERROR`       |
| Foundation이 그대로 저장할 수 없는 `httpOnly` 쿠키        | `PARSE_ERROR`                                              | 확인하지 않음                               |
| `domain`이 URL 호스트와 맞지 않음                         | `DOMAIN_MISMATCH`                                          | `DOMAIN_MISMATCH`                           |
| `domain`이 `com`이나 `co.uk` 같은 public suffix           | `DOMAIN_MISMATCH`. URL 호스트와 같으면 저장함              | 저장하지 않음. `set`과 `setMany`는 `false`로 완료되고, `setSync`와 `setManySync`는 `true`를 반환함 |
| `expires`가 [시간대를 포함한 ISO 8601 날짜와 시각](./types#cookie)이 아님 | `PARSE_ERROR`                      | `PARSE_ERROR`                               |

특수 문자는 `encodeURIComponent` 등으로 먼저 인코딩하세요. `domain`과 URL 호스트를 비교할 때 대소문자는 구분하지 않습니다.

이 검사에서 오류가 나면 아무것도 저장하지 않습니다. 이전 버전은 대개 잘못된 `expires`를 무시하고 세션 쿠키로 저장했습니다. 세션 쿠키를 저장하려면 `expires`를 빼거나 빈 문자열을 넘기세요.
`Set-Cookie` 헤더에는 이 검사를 적용하지 않습니다. 헤더의 `Expires` 속성은 플랫폼이 해석합니다.

## setSync

```ts
setSync(url: string, cookie: Cookie): boolean
```

기본 저장소에 쿠키 하나를 저장합니다. 네이티브 메서드가 오류 없이 끝나면 `true`를 반환합니다. Android에서 쿠키가 받아들여졌는지 알아야 한다면 `set`을 쓰세요.

## set

```ts
set(url: string, cookie: Cookie, useWebKit?: boolean): Promise<boolean>
```

고른 저장소에 쿠키 하나를 저장합니다. iOS의 WebKit 저장소에서는 WebKit이 저장을 마쳤다고 알려 준 뒤에 완료됩니다. Android에서는 CookieManager가 쿠키를 거절하면 `false`로 완료됩니다.

## setManySync

```ts
setManySync(url: string, cookies: Cookie[]): boolean
```

기본 저장소에 여러 쿠키를 저장합니다. 먼저 모든 쿠키를 확인하고, 하나라도 [위 표](#rejected-values)의 검사에서 실패하면 아무것도 저장하지 않습니다. Android에서 domain이 public suffix인 쿠키는 이 검사를 통과하므로, 그 쿠키만 저장되지 않고 나머지는 저장됩니다. 그 뒤 저장하다가 실패하면 이미 저장한 쿠키는 남아 있을 수 있습니다.

## setMany

```ts
setMany(url: string, cookies: Cookie[], useWebKit?: boolean): Promise<boolean>
```

고른 저장소에 여러 쿠키를 저장하며, `setManySync`처럼 먼저 모두 확인합니다. iOS의 WebKit 저장소에서는 쿠키마다 저장이 끝나기를 기다립니다. 오류가 없으면 `true`로 완료됩니다. Android에서는 CookieManager가 쿠키를 하나라도 거절하면 `false`로 완료되고, 나머지 쿠키는 저장됩니다.

## setFromResponseSync

```ts
setFromResponseSync(url: string, value: string): boolean
```

응답의 `Set-Cookie` 헤더에 있는 쿠키를 기본 저장소에 저장합니다. 요청의 `Cookie` 헤더를 넘기지 마세요. 속성은 플랫폼이 해석합니다.

쿠키를 한 줄에 하나씩 넣고 `\n`이나 `\r\n`으로 구분하세요. 빈 문자열을 넘기면 아무것도 저장하지 않고 `true`를 반환합니다.

빈 줄과 공백이나 탭만 있는 줄은 무시합니다. 공백과 탭을 제외하고 줄 구분자에 속하지 않는 CR만 남는 줄은 건너뛰고 `false`를 반환합니다.

나머지 줄에는 다음 규칙을 순서대로 적용합니다. 제어 문자가 있어도 먼저 쿠키 이름을 검사합니다. 저장하지 않은 쿠키가 있으면 `false`를 반환합니다.

- **첫 `;` 앞에 `name=`이 없는 줄이 있을 때:** 넘긴 값의 쿠키를 모두 저장하지 않습니다.
- **검사 대상 중 둘째 줄부터 `Max-Age=` 같은 쿠키 속성으로 시작하는 줄이 있을 때:** 쿠키 하나가 여러 줄로 나뉜 것이므로, 넘긴 값의 쿠키를 모두 저장하지 않습니다.
- **위 검사를 통과한 줄에 탭이 아닌 제어 문자가 있을 때:** 그 쿠키만 저장하지 않고 나머지는 저장합니다.
- **`Domain` 속성이 URL 호스트와 맞지 않거나 `co.uk` 같은 public suffix일 때:** 그 쿠키만 저장하지 않고 나머지는 저장합니다. Android에서는 비동기 메서드만 이 결과를 알려 줍니다.

Android의 `setFromResponseSync`는 CookieManager가 거절한 쿠키를 알려 주지 못합니다. `http://` URL에 `Secure` 쿠키를 저장할 때가 그런 경우입니다.

이전 버전은 이런 경우에도 `true`를 반환했고, iOS와 tvOS에서는 여러 줄을 넘기면 아무것도 저장하지 않았습니다.

## setFromResponse

```ts
setFromResponse(url: string, value: string): Promise<boolean>
```

같은 일을 비동기로 합니다. Android에서는 CookieManager가 거절한 쿠키가 하나라도 있어도 `false`로 완료되고, 나머지 쿠키는 저장됩니다. `useWebKit` 인자가 없으므로 iOS에서는 언제나 공유 저장소에 저장합니다. `Expires` 값에 쉼표가 들어갈 수 있으므로 여러 `Set-Cookie` 헤더를 쉼표로 합치지 마세요.

[타입](./types) · [오류](./errors) · [플랫폼 지원](./platforms)
