# 쿠키 저장

`Cookie` 객체를 저장하거나 raw `Set-Cookie` header를 전달합니다.
전체 HTTP(S) URL과 그 host에 호환되는 cookie domain을 사용하세요.
`Cookie` 객체를 저장할 때 `path`를 생략하면 `/`, `domain`을 생략하면 URL의 host를 사용합니다. Android에서는 `__Host-`로 시작하는 이름에 기본 domain을 지정하지 않습니다.

쿠키를 받는 host는 `domain`에 따라 달라집니다.

| `domain`       | iOS와 tvOS                                                    | Android                     |
| -------------- | ------------------------------------------------------------- | --------------------------- |
| 생략           | URL의 host만                                                  | URL의 host와 하위 도메인    |
| `example.com`  | `httpOnly: true`이면 하위 도메인 포함, 아니면 `example.com`만 | `example.com`과 하위 도메인 |
| `.example.com` | `example.com`과 하위 도메인                                   | `example.com`과 하위 도메인 |

하위 도메인에도 쿠키를 보내려면 앞에 점을 붙이세요. 이 형식은 모든 플랫폼에서 뜻이 같습니다.
iOS와 tvOS에서 `domain` 없이 `httpOnly` 쿠키를 저장하면, 같은 `name`과 `path`로 URL의 host와 하위 도메인에 저장된 기존 쿠키를 대체합니다. `setMany`나 `setManySync` 호출 하나로 둘을 함께 저장하면 둘 다 남습니다.

쿠키의 `name`, `value`, `path`에는 `;`를 넣을 수 없습니다. Android는 `Cookie` 객체를 저장하는 모든 메서드에서, iOS와 tvOS는 `httpOnly`가 `true`일 때 `PARSE_ERROR`로 거부합니다.
Android는 이 필드에 탭을 제외한 제어 문자가 있어도 거부합니다. iOS와 tvOS는 NUL 문자를 거부합니다.
iOS와 tvOS는 Foundation이 입력한 그대로 저장할 수 없는 `httpOnly` 쿠키도 거부합니다. 특수 문자는 `encodeURIComponent` 등으로 먼저 인코딩하세요.

`domain`과 URL host를 비교할 때 대소문자는 구분하지 않습니다.
Apple 플랫폼에서는 `com`이나 `co.uk` 같은 public suffix를 지정하면 `DOMAIN_MISMATCH`로 실패합니다. URL host 자체와 같을 때는 저장합니다.
Android도 이런 쿠키를 저장하지 않습니다. Async 저장 메서드는 `false`로 resolve되고, sync 메서드는 `true`를 반환합니다.

`useWebKit`의 기본값은 `false`입니다. iOS에서 `Cookie` 객체를 저장하는 async 메서드만 WebKit cookie store를 선택할 수 있습니다.
Android의 async 저장 메서드는 CookieManager의 결과를 기다립니다. `http://` URL에 `secure` 쿠키를 저장하는 경우처럼 CookieManager가 쿠키를 거절하면 `false`로 resolve됩니다.
이전 버전은 이때도 `true`로 resolve됐습니다. 앱이 그 쿠키에 의존한다면 결과를 확인하세요. Sync 메서드는 CookieManager가 쿠키를 거절해도 `true`를 반환합니다.
Android의 async 저장 메서드는 쿠키를 디스크에 저장한 뒤 resolve됩니다. Sync 메서드는 디스크 저장을 기다리지 않으므로 이어서 [flush](./lifecycle#flush)를 호출하세요. Apple에서는 시스템이 저장 시점을 정합니다.

저장한 쿠키를 삭제하거나 다시 저장하려면 앞의 저장을 먼저 `await`하세요. iOS와 tvOS에서 `httpOnly: true` 없이 저장하면, `true`가 나와도 이름, domain, path가 같은 기존 `httpOnly` 쿠키가 그대로 남을 수 있습니다. 그 쿠키를 없애려면 [삭제](./deletion)하세요.

`Cookie` 객체의 `expires`가 [시간대를 포함한 ISO 8601 날짜와 시각](./types#cookie)이 아니면 `PARSE_ERROR`로 실패하고 아무것도 저장하지 않습니다.
이전 버전은 대개 이런 값을 무시하고 session cookie로 저장했습니다. Session cookie를 저장하려면 `expires`를 생략하거나 빈 문자열을 전달하세요.
Raw `Set-Cookie` header에는 이 검사를 적용하지 않습니다. Header의 `Expires` 속성은 플랫폼이 해석합니다.

## setSync

```ts
setSync(url: string, cookie: Cookie): boolean
```

기본 cookie store에 쿠키 하나를 저장합니다. Native 메서드가 예외 없이 끝나면 `true`를 반환합니다. Android에서 쿠키가 수락됐는지 알아야 한다면 `set`을 사용하세요.

## set

```ts
set(url: string, cookie: Cookie, useWebKit?: boolean): Promise<boolean>
```

선택한 cookie store에 쿠키 하나를 저장합니다. iOS WebKit에서는 store의 완료 callback을 받은 뒤 Promise가 resolve됩니다. Android에서는 CookieManager가 쿠키를 수락했는지를 반환합니다.

## setManySync

```ts
setManySync(url: string, cookies: Cookie[]): boolean
```

기본 cookie store에 여러 쿠키를 저장하도록 요청합니다. 쓰기를 시작하기 전에 모든 쿠키를 검증합니다. 저장 중 오류가 나더라도 이미 저장한 쿠키를 transaction처럼 rollback한다고 보장하지는 않습니다.

## setMany

```ts
setMany(url: string, cookies: Cookie[], useWebKit?: boolean): Promise<boolean>
```

선택한 cookie store에 여러 쿠키를 저장합니다. Apple WebKit에서는 완료 callback을 기다립니다. 작업이 예외 없이 끝나면 `true`로 resolve됩니다. Android에서는 CookieManager가 쿠키를 하나라도 거절하면 `false`이며, 나머지 쿠키는 그대로 저장됩니다.

## setFromResponseSync

```ts
setFromResponseSync(url: string, value: string): boolean
```

Raw `Set-Cookie` 문자열의 쿠키를 기본 cookie store에 저장합니다. `value`에는 응답의 `Set-Cookie` header를 전달하세요. 요청의 `Cookie` header를 받는 인자가 아닙니다. 속성은 플랫폼이 해석합니다.

쿠키를 한 줄에 하나씩 넣고 `\n`이나 `\r\n`으로 구분하세요. 빈 문자열을 전달하면 아무것도 저장하지 않고 `true`를 반환합니다.

저장하지 않은 쿠키가 있으면 `false`를 반환합니다.

- **첫 `;` 앞에 `name=`이 없는 줄이 있을 때:** 전달한 값의 쿠키를 모두 저장하지 않습니다.
- **둘째 줄부터 `Max-Age=` 같은 쿠키 속성으로 시작하는 줄이 있을 때:** 쿠키 하나가 여러 줄로 나뉜 것이므로, 전달한 값의 쿠키를 모두 저장하지 않습니다.
- **탭을 제외한 제어 문자가 들어 있는 줄이 있을 때:** 그 쿠키만 저장하지 않고 나머지는 저장합니다.
- **`Domain` 속성이 URL host와 맞지 않거나 `co.uk` 같은 public suffix일 때:** 그 쿠키만 저장하지 않고 나머지는 저장합니다. Android에서는 async 메서드만 이 결과를 알려 줍니다.

Android의 `setFromResponseSync`는 CookieManager가 거절한 쿠키를 알려 주지 못합니다. `http://` URL에 `Secure` 쿠키를 저장할 때가 그런 경우입니다.

이전 버전은 이런 경우에도 `true`를 반환했습니다. iOS와 tvOS에서는 여러 줄을 전달하면 아무것도 저장하지 않았습니다.

## setFromResponse

```ts
setFromResponse(url: string, value: string): Promise<boolean>
```

[setFromResponseSync](#setfromresponsesync)의 async 메서드입니다. Android에서는 CookieManager가 쿠키를 하나라도 거절해도 `false`이며, 나머지 쿠키는 그대로 저장됩니다. `useWebKit` 인자는 없습니다. `Expires` 값에는 쉼표가 들어갈 수 있으므로, 여러 `Set-Cookie` header를 쉼표로 합치지 마세요.

[Types](./types) · [Errors](./errors) · [플랫폼 지원](./platforms)
