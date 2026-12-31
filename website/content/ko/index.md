---
layout: home
title: React Native 네이티브 쿠키 라이브러리
home:
  title: "Native 쿠키를\n하나의 API로."
  lead: iOS, Android, tvOS에서 HTTP 쿠키를 읽고, 쓰고, 삭제합니다. 동기 호출을 쓰거나 WebKit과 네트워크 작업을 await합니다.
  install: |-
    npm install @nitro-cookies/react-native@next \
      react-native-nitro-modules@1.0.0-nightly.145.g8bde43445887 \
      nitro-core@1.0.0-nightly.145.g8bde43445887
  mascot: { width: 640, height: 569 }
  actions:
    - { text: 설치하기, link: /ko/start/installation }
    - { text: API 보기, link: /ko/reference/ }
  tasksTitle: 무엇을 하려고 하나요?
  tasks:
    - text: 첫 쿠키 저장하기
      link: /ko/start/first-cookie
      details: 쿠키를 저장하고 다시 읽은 뒤 요청 헤더를 만듭니다.
    - text: WebView와 로그인 공유하기
      link: /ko/guides/webviews
      details: WebView가 사용하는 cookie store를 고릅니다.
    - text: 요청에 쿠키 보내기
      link: /ko/guides/request-headers
      details: 정확한 URL에 맞는 Cookie 헤더를 만듭니다.
    - text: 쿠키 하나만 삭제하기
      link: /ko/guides/scoped-deletion
      details: 이름, domain, path를 맞춰 삭제합니다.
    - text: "@react-native-cookies/cookies에서 옮기기"
      link: /ko/guides/migration
      details: 호출 방법과 동작 차이를 비교합니다.
    - text: 쿠키가 보이지 않는 원인 찾기
      link: /ko/guides/troubleshooting
      details: URL, cookie store, WebView provider를 확인합니다.
---

<LibraryHome>

<div>

## 플랫폼마다 쿠키를 보관하는 곳이 다릅니다 {#each-platform-keeps-cookies-in-its-own-store}

쿠키는 cookie store 사이를 이동하지 않습니다. 저장한 곳에서 읽으세요.

```ts
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://api.example.com";

await NitroCookies.set(url, {
  name: "session",
  value: "server-issued-token",
  path: "/",
  secure: true,
});
const cookies = await NitroCookies.get(url);
```

</div>

| 플랫폼 | 기본 cookie store | `useWebKit` 사용 |
| --- | --- | --- |
| iOS | 공유 쿠키 저장소 | 기본 WebKit store |
| tvOS | 공유 쿠키 저장소 | 오류 |
| Android | CookieManager | 영향 없음 |

</LibraryHome>
