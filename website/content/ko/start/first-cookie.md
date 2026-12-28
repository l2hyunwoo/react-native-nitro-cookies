---
description: "React Native에서 세션 쿠키를 저장하고, 다시 읽고, 요청 헤더를 만들고, 지웁니다."
---

# 첫 쿠키 저장하기

쿠키를 저장하고 다시 읽은 뒤, 그 쿠키로 요청 헤더를 만들어 봅니다.
먼저 라이브러리를 [설치](./installation)하고 다시 빌드한 앱을 실행하세요.
Android에서는 앱에 WebView 화면이 없더라도 기기에 정상적으로 동작하는 WebView provider가 있어야 합니다.

## 1. 쿠키 저장

시험용 버튼의 async 함수처럼 `await`를 쓸 수 있는 곳에서 실행하세요.

```ts
import NitroCookies from "react-native-nitro-cookies";

const url = "https://api.example.com";

await NitroCookies.set(url, {
  name: "demo_session",
  value: "demo-token",
  path: "/",
  secure: true,
});
```

쿠키는 기본 저장소에 들어갑니다. iOS와 tvOS에서는 공유 저장소이고 Android에서는 CookieManager입니다.
`demo-token`은 예제에 쓴 값입니다. 실제 로그인에는 서버가 발급한 토큰을 쓰세요.

## 2. 값 읽기 {#_2-값-조회}

```ts
const cookies = await NitroCookies.get(url);
const matches = cookies.demo_session?.value === "demo-token";
// 저장한 값을 읽을 수 있으면 true
```

`get`은 쿠키 이름을 키로 쓰는 객체를 반환합니다. 맞는 쿠키가 없으면 `{}`를 반환합니다.
이름이 같은 쿠키가 여러 개일 수 있다면 [`getList`](../reference/reading#getlist)를 쓰세요.

Android에서 `set()`은 CookieManager에 저장을 요청하기만 하고 결과를 기다리지 않습니다. 그래서 바로 읽으면 비어 있을 수 있습니다. `await set()`이 끝났다고 쿠키가 저장됐다는 뜻은 아니므로, 인증에 쓰기 전에 다시 읽어서 확인하세요.

```ts
async function waitForCookie(url: string, name: string, value: string) {
  for (let attempt = 0; attempt < 20; attempt++) {
    const cookies = await NitroCookies.get(url);
    if (cookies[name]?.value === value) return true;
    await new Promise<void>((resolve) => setTimeout(resolve, 100));
  }
  return false; // 약 2초 동안 읽을 수 없었음
}
```

## 3. 요청 헤더 만들기 {#_3-request-header-생성}

```ts
const header = await NitroCookies.getCookieHeader(url);
// demo_session=demo-token 포함
```

실제로 요청할 URL을 path까지 모두 넘기세요. 헤더를 보내는 방법은 [요청 헤더 보내기](../guides/request-headers)에 있습니다.
실제 인증 쿠키는 로그에 남기지 마세요.

## 4. 예제용 쿠키 삭제

```ts
await NitroCookies.clearByName(url, "demo_session");
```

이 쿠키는 이름이 겹치지 않고 path가 `/`라서 이름만으로 지울 수 있습니다. 이름이 같은 쿠키가 여러 개라면 [쿠키 하나만 삭제하기](../guides/scoped-deletion)를 참고하세요.

쿠키가 보이지 않으면 [문제 해결](../guides/troubleshooting#저장은-성공했는데-바로-조회하면-비어-있을-때)을 참고하세요.
