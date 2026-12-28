---
description: "clearCookie, clearByName, clearAll, clearCookieSync, clearByNameSync와 플랫폼별 동작의 레퍼런스입니다."
---

# 쿠키 삭제

쿠키 하나를 정확히 지우려면 `clearCookie`에 이름, domain, path를 넘기세요. `clearByName`은 이름만 넘기면 되지만 다른 쿠키를 지우거나 원하는 쿠키를 남겨 둘 수 있습니다.
`useWebKit`의 기본값은 `false`입니다. 이 인자를 받는 메서드에 `true`를 넘기면 iOS의 WebKit 저장소에서 삭제합니다.

`CookieIdentifier`에는 `name`과 `/`로 시작하는 `path`가 필요합니다. `domain`은 host-only 쿠키, 즉 하위 도메인에는 보내지 않고 한 호스트에만 보내는 쿠키를 지울 때만 빼세요. `domain`을 넣으면 그 domain으로 저장된 쿠키를 지웁니다.
값이 잘못되면 `PARSE_ERROR`로, domain이 URL과 맞지 않으면 `DOMAIN_MISMATCH`로 실패합니다. 두 경우 모두 쿠키는 바뀌지 않습니다.

쿠키를 삭제하기 전에 `set`, `setMany`, `setFromResponse`가 반환한 Promise를 먼저 `await`하세요. 그러지 않으면 삭제가 먼저 끝나서 쿠키가 남을 수 있습니다.

`httpOnly` 쿠키는 `clearCookie`나 `clearByName`으로 삭제하세요. `expires`를 지난 시각으로 바꿔 다시 저장하는 방법은 쓰지 마세요. iOS와 tvOS에서 `httpOnly: true` 없이 저장하면 `true`가 나와도 쿠키가 남을 수 있습니다.

Android의 비동기 메서드는 삭제한 결과를 디스크에 저장한 뒤에 완료됩니다. 동기 메서드 뒤에는 [flush](./lifecycle#flush)를 호출하세요. 그러지 않으면 저장하기 전에 프로세스가 끝났을 때 삭제한 쿠키가 다시 나타날 수 있습니다.

## clearCookieSync

```ts
clearCookieSync(url: string, identifier: CookieIdentifier): void
```

**1.3.0부터 지원합니다.** 기본 저장소에서 이름, domain, path가 모두 같은 쿠키를 삭제합니다. iOS와 tvOS에서는 그런 쿠키가 없으면 아무 일도 하지 않습니다. Android에서는 삭제를 요청하기만 하고 결과를 기다리지 않으며, 그 쿠키가 있었는지도 알려 주지 않습니다.

## clearCookie

```ts
clearCookie(url: string, identifier: CookieIdentifier, useWebKit?: boolean): Promise<void>
```

**1.3.0부터 지원합니다.** 고른 저장소에서 이름, domain, path가 모두 같은 쿠키를 삭제합니다. Android에서는 CookieManager의 결과를 기다리며, CookieManager가 거절하면 호출이 실패합니다. 그 쿠키가 있었는지는 알려 주지 않습니다. Secure 쿠키를 삭제하려면 HTTPS URL을 쓰세요.

## clearByNameSync

```ts
clearByNameSync(url: string, name: string): boolean
```

기본 저장소에서 이름으로 쿠키를 삭제합니다. iOS와 tvOS에서는 처음 찾은 쿠키 하나를 지웁니다. Android에서는 path가 `/`이고 domain이 URL의 호스트인 쿠키를 지우려고 시도합니다. `true`를 반환해도 원하는 쿠키가 남아 있을 수 있습니다.

## clearByName

```ts
clearByName(url: string, name: string, useWebKit?: boolean): Promise<boolean>
```

같은 일을 비동기로 하며, iOS의 WebKit 저장소도 쓸 수 있습니다. 이름이 같은 쿠키가 여러 path나 domain에 있다면 `clearCookie`를 쓰세요.

## clearAll

```ts
clearAll(useWebKit?: boolean): Promise<boolean>
```

다른 사이트의 쿠키까지 고른 저장소의 쿠키를 모두 삭제합니다. URL은 받지 않습니다. iOS와 tvOS에서는 끝나면 `true`를 반환하고, Android에서는 CookieManager가 쿠키를 하나라도 삭제했는지를 반환합니다. 저장소를 완전히 비우려는 경우에만 쓰세요.

[타입](./types) · [오류](./errors) · [플랫폼 지원](./platforms)
