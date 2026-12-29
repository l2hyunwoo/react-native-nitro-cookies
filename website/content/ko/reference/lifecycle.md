---
description: "Android에서 flush로 쿠키를 디스크에 저장하고 세션 쿠키를 지웁니다."
---

# 세션 쿠키와 디스크 저장 {#session-cookie와-디스크-저장}

이 메서드들은 Android에서만 쿠키를 바꾸거나 디스크에 저장합니다. iOS와 tvOS에서는 아무 일도 하지 않으므로 여러 플랫폼이 함께 쓰는 코드에서 호출해도 됩니다.
URL이나 `useWebKit` 인자는 받지 않습니다.

## flush

```ts
flush(): Promise<void>
```

Android에서는 `CookieManager.flush()`를 호출해 지금 있는 쿠키를 디스크에 저장합니다.
쿠키를 저장하거나 삭제하는 비동기 메서드는 완료되기 전에 이 일을 이미 합니다. 동기 메서드 뒤에는 `flush`를 호출하세요. 호출하지 않으면 CookieManager가 최대 30초 뒤에 저장하며, 그 전에 프로세스가 끝나면 바뀐 내용이 사라집니다.

iOS와 tvOS에서는 아무 일도 하지 않고 완료되며, WebKit 저장소도 저장하지 않습니다.

## removeSessionCookies

```ts
removeSessionCookies(): Promise<boolean>
```

Android에서는 만료 시각이 없는 세션 쿠키를 삭제하고, 시스템이 삭제한 쿠키가 있는지를 반환합니다. iOS와 tvOS에서는 아무것도 삭제하지 않고 `false`를 반환합니다.

[타입](./types) · [오류](./errors) · [플랫폼 지원](./platforms)
