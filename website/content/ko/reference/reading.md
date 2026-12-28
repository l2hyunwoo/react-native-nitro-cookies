---
description: "쿠키를 사전이나 목록으로 읽는 get, getList, getAll, getAllList의 레퍼런스입니다."
---

# 쿠키 조회

URL에 맞는 쿠키를 이름으로 찾으려면 `get`을, 이름이 같은 것까지 모두 보려면 `getList`를 쓰세요. 맞는 쿠키가 없으면 `get`은 `{}`를, `getList`는 `[]`를 반환합니다.

`useWebKit`의 기본값은 `false`입니다. iOS에서 `true`를 넘기면 WebKit 저장소를 읽습니다. tvOS에서는 `true`를 넘기면 거부되고, Android는 이 인자를 무시합니다.

iOS와 tvOS에서 URL을 받는 메서드는 domain만 보고 쿠키를 고르므로 실제 요청에는 보내지 않을 쿠키도 나올 수 있습니다. 요청에 보낼 쿠키가 필요하면 [`getCookieHeader`](./requests)를 쓰세요.
저장된 쿠키의 domain이 `co.uk`처럼 여러 사이트가 함께 쓰는 public suffix이면 이 메서드들은 그 쿠키를 건너뜁니다. 이런 쿠키를 찾아 지우려면 [getAllList](#getalllist)와 [clearCookie](./deletion#clearcookie)를 쓰세요.

## getSync

```ts
getSync(url: string): Cookies
```

기본 저장소를 읽어 쿠키 이름을 키로 쓰는 객체를 반환합니다. 이름이 같은 쿠키가 여러 개면 나중에 나온 것만 남습니다.

Android에서 `domain`은 URL의 호스트이고 `path`는 `/`입니다. 쿠키를 저장할 때 쓴 값과 다를 수 있습니다.

## get

```ts
get(url: string, useWebKit?: boolean): Promise<Cookies>
```

고른 저장소를 비동기로 읽습니다. 결과의 형태는 `getSync`와 같습니다.

## getListSync

```ts
getListSync(url: string): Cookie[]
```

**1.3.0부터 지원합니다.** 기본 저장소에서 URL에 맞는 쿠키를 이름이 같은 것까지 모두 반환합니다. iOS와 tvOS에서는 항목마다 저장된 domain과 path가 들어 있습니다. Android에서는 `name`과 `value`만 있습니다.

## getList

```ts
getList(url: string, useWebKit?: boolean): Promise<Cookie[]>
```

**1.3.0부터 지원합니다.** 고른 저장소를 비동기로 읽습니다. 결과의 형태는 `getListSync`와 같고, 순서는 시스템이 돌려준 그대로입니다.
Android의 항목에는 domain과 path가 없어서 항목만 보고는 쿠키를 삭제할 수 없습니다. 쿠키를 저장할 때 쓴 값을 보관하세요.

## getAll

```ts
getAll(useWebKit?: boolean): Promise<Cookies>
```

iOS나 tvOS에서 고른 저장소의 쿠키를 domain과 관계없이 모두 읽습니다. 이름이 같은 쿠키가 여러 개면 domain이 달라도 하나만 남습니다. Android에서는 `PLATFORM_UNSUPPORTED`로 거부됩니다.

## getAllList

```ts
getAllList(useWebKit?: boolean): Promise<Cookie[]>
```

**1.3.0부터 지원합니다.** iOS나 tvOS에서 고른 저장소의 쿠키를 이름이 같은 것까지 모두 읽습니다. 항목마다 저장된 domain과 path가 들어 있습니다. Android에서는 `PLATFORM_UNSUPPORTED`로 거부됩니다.

[타입](./types) · [오류](./errors) · [플랫폼 지원](./platforms)
