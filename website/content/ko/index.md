---
layout: home
title: React Native 네이티브 쿠키 라이브러리
home:
  title: "네이티브 쿠키를\n하나의 API로."
  lead: iOS, Android, tvOS에서 HTTP 쿠키를 읽고, 쓰고, 삭제합니다. 자주 쓰는 작업은 동기 메서드로도 호출할 수 있고, WebKit이나 네트워크를 쓰는 작업은 Promise를 반환합니다. React Native 0.88 이상이 필요하고, iOS에서는 Swift Package Manager를 써야 합니다. NitroUI 앱용 패키지는 따로 있습니다.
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
      details: WebView가 읽는 쿠키 저장소에 쿠키를 저장합니다.
    - text: 요청에 쿠키 보내기
      link: /ko/guides/request-headers
      details: 요청할 URL에 맞는 Cookie 헤더를 만듭니다.
    - text: 쿠키 하나만 삭제하기
      link: /ko/guides/scoped-deletion
      details: 이름, domain, path를 맞춰 삭제합니다.
    - text: "@react-native-cookies/cookies에서 옮기기"
      link: /ko/guides/migration
      details: 패키지를 바꾸고, 앱이 쿠키에 기대하는 동작을 확인합니다.
    - text: 쿠키가 보이지 않는 원인 찾기
      link: /ko/guides/troubleshooting
      details: URL, 쿠키 저장소, WebView provider를 확인합니다.
---

<LibraryHome>

<div>

## 플랫폼마다 쿠키를 보관하는 곳이 다릅니다 {#each-platform-keeps-cookies-in-its-own-store}

쿠키는 저장한 곳에만 남고 다른 저장소로 옮겨지지 않으니 저장한 곳에서 읽으세요.

React Native에 들어 있는 `fetch`는 기본 저장소의 쿠키를 알아서 보내고, 새로 받은 쿠키도 그곳에 저장합니다. `fetch`로 로그인만 유지하면 되는 앱에는 이 라이브러리가 필요 없을 수 있습니다.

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

| 플랫폼 | 기본 저장소 | `useWebKit`을 켰을 때 |
| --- | --- | --- |
| iOS | 공유 저장소 | 기본 WebKit 저장소 |
| tvOS | 공유 저장소 | 오류 |
| Android | CookieManager | 효과 없음 |

</LibraryHome>
