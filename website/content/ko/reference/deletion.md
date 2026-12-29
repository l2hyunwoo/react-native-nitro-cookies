# 쿠키 삭제

이름이 같은 쿠키를 모두 삭제하려면 `clearByName`을, 쿠키 하나만 정확히 삭제하려면 `clearCookie`를 사용하세요.
`useWebKit`의 기본값은 `false`입니다. 이 인자를 받는 메서드에서는 iOS WebKit cookie store를 선택할 수 있습니다.

`CookieIdentifier`에는 `name`과 `/`로 시작하는 절대 `path`가 필요합니다. Host-only 쿠키를 삭제할 때만 `domain`을 생략하세요. `domain`을 지정하면 그 scope의 쿠키를 선택합니다.
식별 정보가 잘못되면 `PARSE_ERROR`, URL과 domain이 호환되지 않으면 `DOMAIN_MISMATCH`로 실패합니다. 쿠키를 변경하기 전에 이 조건들을 검증합니다.

쿠키를 삭제하기 전에 `set`, `setMany`, `setFromResponse`가 반환한 Promise를 먼저 `await`하세요. 그러지 않으면 삭제가 먼저 끝나서 쿠키가 남을 수 있습니다.

`httpOnly` 쿠키는 `clearCookie`나 `clearByName`으로 삭제하세요. `expires`를 지난 시각으로 바꿔 다시 저장하는 방법은 쓰지 마세요. iOS와 tvOS에서 `httpOnly: true` 없이 저장하면 `true`가 나와도 쿠키가 남을 수 있습니다.

Android의 async 삭제 메서드는 변경을 디스크에 저장한 뒤 resolve됩니다. Sync 삭제 메서드 뒤에는 [flush](./lifecycle#flush)를 호출하세요. 호출하지 않고 프로세스가 종료되면 삭제한 쿠키가 다시 나타날 수 있습니다.

## clearCookieSync

```ts
clearCookieSync(url: string, identifier: CookieIdentifier): void
```

**1.3.0부터 지원합니다.** 기본 cookie store에서 식별 정보가 일치하는 쿠키를 삭제합니다. 반환형은 `void`입니다. Apple에서는 일치하는 쿠키가 없으면 아무 작업도 하지 않습니다. Android에서는 쿠키를 만료시키는 쓰기를 요청하며, 쓰기의 수락 여부나 쿠키의 존재 여부는 확인하지 않습니다.

## clearCookie

```ts
clearCookie(url: string, identifier: CookieIdentifier, useWebKit?: boolean): Promise<void>
```

**1.3.0부터 지원합니다.** 선택한 cookie store에서 식별 정보가 일치하는 쿠키를 삭제합니다. Android에서는 CookieManager가 쓰기를 수락할 때까지 기다립니다. CookieManager가 쓰기를 거절하면 오류로 처리합니다. 삭제 전에 쿠키가 존재했는지는 알 수 없습니다. Secure 쿠키를 삭제하려면 HTTPS를 사용하세요.

## clearByNameSync

```ts
clearByNameSync(url: string, name: string): boolean
```

기본 cookie store에서 이름이 같은 쿠키를 모두 삭제합니다. `true`를 반환하면 `getSync(url)` 결과에 그 이름이 없습니다. `false`는 그 이름의 쿠키가 없었다는 뜻입니다.

- **Android:** 전달한 URL로 전송되는 쿠키만 삭제합니다. 쿠키의 path를 포함한 URL을 사용하고, Secure 쿠키에는 HTTPS를 사용하세요. 쿠키가 남아 있으면 `STORAGE_ERROR`로 실패합니다.
- **Apple:** Domain이 일치하면 모든 path의 쿠키를 삭제합니다. 예를 들어 `api.example.com`에서 삭제하면 `example.com`에만 전송되는 같은 이름의 쿠키도 삭제됩니다.

여러 subdomain이 함께 쓰는 상위 domain의 쿠키도 삭제될 수 있습니다. 이전 버전은 쿠키 하나만 삭제하고 나머지를 남길 수 있었습니다. 쿠키 하나만 삭제하려면 [clearCookie](#clearcookie)를 사용하세요.

## clearByName

```ts
clearByName(url: string, name: string, useWebKit?: boolean): Promise<boolean>
```

[clearByNameSync](#clearbynamesync)의 async 메서드입니다. iOS WebKit cookie store를 선택하는 인자를 받습니다.

## clearAll

```ts
clearAll(useWebKit?: boolean): Promise<boolean>
```

선택한 cookie store 전체를 비웁니다. 앱이 요청하는 domain 외의 쿠키도 삭제하며, URL 인자는 받지 않습니다. Apple에서는 완료 후 `true`를 반환하고, Android에서는 CookieManager가 쿠키를 하나라도 삭제했는지 반환합니다. Cookie store 전체를 비우려는 경우에만 사용하세요.

[Types](./types) · [Errors](./errors) · [플랫폼 지원](./platforms)
