---
description: "요청 헤더를 만드는 getCookieHeader와 응답 쿠키를 읽는 getFromResponse의 레퍼런스입니다."
---

# Cookie 헤더와 응답 쿠키 {#cookie-header와-응답-쿠키}

`getCookieHeader`는 저장소를 읽어 요청에 넣을 헤더를 만듭니다. `getFromResponse`는 직접 `GET` 요청을 보내고 응답에 있는 쿠키를 반환합니다. 앱이 이미 받은 `Response` 객체를 읽는 메서드가 아닙니다.

실제로 요청할 HTTP(S) URL을 넘기세요. 쿠키가 없으면 헤더 메서드는 `''`를, `getFromResponse`는 `{}`를, `getFromResponseList`는 `[]`를 반환합니다.

## getCookieHeaderSync

```ts
getCookieHeaderSync(url: string): string
```

기본 저장소에서 요청에 바로 넣을 수 있는 `Cookie` 헤더를 만듭니다. iOS와 tvOS에서는 호스트, path, `secure` 설정이 URL에 맞고 만료되지 않은 쿠키를 넣습니다. Android에서는 CookieManager가 고릅니다. 맞는 쿠키 가운데 이름이 같은 것이 여러 개면 모두 넣습니다.

## getCookieHeader

```ts
getCookieHeader(url: string, useWebKit?: boolean): Promise<string>
```

같은 헤더를 비동기로 반환합니다. `useWebKit`의 기본값은 `false`이고, iOS에서 `true`를 넘기면 WebKit 저장소를 읽습니다. tvOS에서는 `true`를 넘기면 거부됩니다. 헤더에는 `httpOnly` 쿠키도 들어갈 수 있습니다.

## getFromResponse

```ts
getFromResponse(url: string): Promise<Cookies>
```

네이티브 `GET` 요청을 보내고, 응답에 있는 쿠키를 이름을 키로 쓰는 객체로 반환합니다. 요청 헤더나 본문을 넣을 수 없으므로 범용 HTTP 클라이언트로 쓰지 마세요. 응답 쿠키가 저장소에도 저장되는지는 플랫폼마다 다릅니다.

## getFromResponseList

```ts
getFromResponseList(url: string): Promise<Cookie[]>
```

**1.3.0부터 지원합니다.** `getFromResponse`와 같은 요청을 보내지만 이름이 같은 쿠키까지 모두 목록으로 반환합니다. 항목에는 헤더에서 읽은 필드가 들어 있습니다. 리디렉션을 어떻게 처리할지, 쿠키를 자동으로 저장할지는 플랫폼이 정합니다.

[타입](./types) · [오류](./errors) · [플랫폼 지원](./platforms)
