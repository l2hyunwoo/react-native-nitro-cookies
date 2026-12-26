# Session cookie와 디스크 저장

이 메서드들은 Android에서만 쿠키를 변경하거나 디스크에 저장합니다. Apple에서는 기존 API와의 호환성을 위해 아무 작업도 하지 않습니다.
URL을 지정하거나 WebKit cookie store를 선택하는 인자는 받지 않습니다.

## flush

```ts
flush(): Promise<void>
```

Android에서는 `CookieManager.flush()`를 호출해 현재 쿠키를 디스크에 저장합니다. Promise는 값을 반환하지 않고 resolve됩니다. Async 저장·삭제 메서드는 resolve되기 전에 이 작업을 이미 수행합니다. Sync 저장·삭제 메서드 뒤에는 `flush`를 호출하세요. 호출하지 않으면 CookieManager가 최대 30초 뒤에 저장하며, 그 전에 프로세스가 종료되면 변경이 사라집니다. iOS와 tvOS에서는 아무 작업 없이 완료되며, WebKit cookie store도 flush하지 않습니다.

## removeSessionCookies

```ts
removeSessionCookies(): Promise<boolean>
```

Android에서는 만료 시각이 없는 session cookie를 삭제하고, 플랫폼이 알려 주는 삭제 여부를 반환합니다. iOS와 tvOS에서는 쿠키를 삭제하지 않고 `false`를 반환합니다.

[Types](./types) · [Errors](./errors) · [플랫폼 지원](./platforms)
