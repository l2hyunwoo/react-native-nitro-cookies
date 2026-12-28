---
description: "이름, 도메인, 경로로 쿠키 하나만 지우고 이름이 같은 다른 쿠키는 남깁니다."
---

# 쿠키 하나만 삭제하기 {#scope를-지정해-쿠키-삭제}

이름은 같지만 domain이나 path가 다른 쿠키가 여러 개 있을 수 있습니다. 그중 하나만 지우려면 쿠키를 저장할 때 쓴 `name`, `domain`, `path`를 `clearCookie`에 넘기세요. domain과 path는 [쿠키 저장소와 범위](../concepts/storage#name-domain-path로-쿠키-구분)에서 설명합니다.

## iOS와 tvOS: 먼저 쿠키를 읽기 {#apple-조회한-식별-정보-그대로-사용}

```ts
import NitroCookies from "react-native-nitro-cookies";

const url = "https://api.example.com/admin";
const cookies = await NitroCookies.getList(url);
const target = cookies.find(
  (cookie) => cookie.name === "session" && cookie.path === "/admin",
);

if (target?.path) {
  await NitroCookies.clearCookie(url, {
    name: target.name,
    domain: target.domain,
    path: target.path,
  });
}
```

`getList`는 앞의 점까지 포함해 저장된 domain을 그대로 반환합니다. 이 값을 바꾸지 말고 넘기세요.
쿠키가 iOS의 WebKit 저장소에 있다면 `getList`와 `clearCookie`에 모두 `true`를 넘기세요.
맞는 쿠키가 없으면 `clearCookie`는 아무것도 바꾸지 않고 성공합니다.

## Android: 저장할 때 쓴 값을 보관하기 {#android-저장할-때-scope-보관}

Android의 `getList`는 domain과 path를 알려 주지 못합니다. 쿠키를 저장할 때 쓴 값을 앱에 보관하세요.

```ts
const url = "https://api.example.com/admin";
const scope = { name: "session", domain: "api.example.com", path: "/admin" };

await NitroCookies.set(url, {
  ...scope,
  value: "server-issued-token",
  secure: true,
});
await NitroCookies.clearCookie(url, scope);
```

Android에서는 `domain` 앞에 점이 있든 없든 결과가 같습니다.

`set`에 `domain`을 넣지 않았다면 Android는 URL의 호스트를 domain으로 저장합니다. 삭제할 때는 그 호스트를 `domain`에 넣으세요.
이름이 `__Host-`로 시작하는 쿠키는 예외입니다. HTTPS URL, `secure: true`, path `/`로 저장하고 `domain`은 넣지 마세요. 삭제할 때도 `domain`을 빼세요.

`domain`은 host-only 쿠키, 즉 하위 도메인에는 보내지 않고 한 호스트에만 보내는 쿠키를 지울 때만 빼세요. Android에서는 `Domain`이 없는 `Set-Cookie` 헤더를 저장하면 host-only 쿠키가 됩니다.
Secure 쿠키를 삭제하려면 HTTPS URL을 쓰세요.

## 완료 시점과 입력 검증

| 메서드            | iOS, tvOS                    | Android                                                              |
| ----------------- | ---------------------------- | -------------------------------------------------------------------- |
| `clearCookie`     | 쿠키를 삭제한 뒤 완료됩니다  | CookieManager의 결과를 기다리고, 받아들이지 않으면 거부됩니다        |
| `clearCookieSync` | 쿠키를 삭제한 뒤 반환합니다  | 삭제를 요청하기만 하고 결과를 기다리지 않습니다                      |

두 메서드 모두 그 쿠키가 있었는지는 알려 주지 않습니다.

이름이 올바르고, path가 `/`로 시작하고, domain이 URL과 맞아야 합니다. 그렇지 않으면 쿠키를 바꾸기 전에 실패합니다. 자세한 동작은 [쿠키 삭제](../reference/deletion)와 [오류](../reference/errors)에서 확인하세요.

## 다른 domain을 유지하며 로그아웃 {#targeted-logout}

로그인에 쓰는 모든 쿠키의 `name`, `domain`, `path`를 앱에 적어 두세요. 이름이 같아도 path가 다르면 다른 쿠키입니다.
iOS에서는 로그인에 어느 저장소를 썼는지도 기억해야 합니다.

```ts
import NitroCookies, {
  type CookieIdentifier,
} from "react-native-nitro-cookies";

const url = "https://api.example.com/account";
const identities: CookieIdentifier[] = [
  { name: "session", domain: "api.example.com", path: "/" },
  { name: "session", domain: "api.example.com", path: "/account" },
];

for (const identity of identities) {
  await NitroCookies.clearCookie(url, identity);
}
```

이 예제는 기본 저장소에서 이 두 쿠키만 삭제합니다. iOS와 tvOS에서는 `api.example.com`과 `.api.example.com`이 서로 다르므로 `getList`가 반환한 domain을 쓰세요.
iOS의 WebKit 저장소로 로그인했다면 `clearCookie`를 호출할 때마다 세 번째 인자에 `true`를 넘기세요.
서로 관계없는 domain의 쿠키라면 domain마다 그에 맞는 URL로 `clearCookie`를 호출하세요.

`clearAll`은 다른 사이트의 쿠키까지 저장소의 쿠키를 모두 삭제합니다. 저장소를 완전히 비우려는 경우에만 쓰세요.
쿠키를 삭제해도 서버의 세션은 끝나지 않고, 다른 저장소나 HTTP 클라이언트에 있는 인증 정보도 지워지지 않습니다. 서버에서도 로그아웃하고 클라이언트에 남은 정보도 함께 정리하세요.
