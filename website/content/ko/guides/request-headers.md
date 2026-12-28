# 요청 헤더 보내기 {#request-header-보내기}

직접 보내는 요청에 넣을 `Cookie` 헤더를 만듭니다.

React Native에 들어 있는 `fetch`는 기본 저장소의 쿠키를 알아서 보내므로 대부분은 이 작업이 필요 없습니다. 다음과 같을 때 헤더를 직접 만드세요.

- 쓰고 있는 HTTP 클라이언트가 기본 저장소의 쿠키를 보내지 않을 때
- iOS에서 쿠키가 WebKit 저장소에 있을 때(예: WebView에서 로그인한 경우)

## 헤더를 만들어 요청에 넣기 {#header를-조회한-뒤-요청에-전달}

```ts
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://api.example.com/admin/profile";
const cookieHeader = await NitroCookies.getCookieHeader(url);

const response = await fetch(url, {
  credentials: "omit",
  headers: cookieHeader ? { Cookie: cookieHeader } : {},
});
```

`credentials: "omit"`을 넣으면 `fetch`가 쿠키를 따로 붙이지 않습니다. 빼면 iOS에서 같은 쿠키가 헤더에 두 번 들어갈 수 있습니다. 이 옵션을 넣으면 응답으로 받은 쿠키도 저장하지 않습니다.

iOS에서는 이 옵션이 리디렉션에 적용되지 않습니다. 서버가 요청을 리디렉션하면 `fetch`는 기본 저장소에서 새 URL에 맞는 쿠키를 찾아 새 요청에 넣고, 직접 넣은 `Cookie` 헤더는 다시 보내지 않습니다.

`getCookieHeader`는 기본 저장소를 읽습니다. iOS의 WebKit 저장소를 읽으려면 `getCookieHeader(url, true)`를 호출하세요. Promise 없이 기본 저장소를 읽으려면 `getCookieHeaderSync(url)`을 호출하면 됩니다.

URL은 path까지 모두 넘기세요. `/admin` 쿠키는 `/admin/profile`에는 맞지만 `/administrator`에는 맞지 않습니다. Secure 쿠키를 보내려면 HTTPS여야 합니다. URL에 맞는 쿠키라면 `httpOnly` 쿠키도, 이름이 같은 쿠키도 모두 헤더에 들어갑니다.
맞는 쿠키가 없으면 `''`를 반환하며, 이때 예제는 `Cookie` 헤더를 보내지 않습니다.

## 요청 URL이 바뀌면 다시 만들기 {#요청-url이-바뀌면-다시-생성}

만든 헤더는 넘긴 URL에만 맞습니다. URL이 바뀌면 다시 만드세요.
인증 헤더를 다른 호스트에 보내지 마세요. 리디렉션으로 옮겨 간 주소도 마찬가지입니다. 리디렉션을 따라갈지, 그때 어떤 헤더를 보낼지는 HTTP 클라이언트가 정합니다.

`get`이나 `getList`의 결과로 헤더를 만들지 마세요. iOS와 tvOS에서는 요청에 보내면 안 되는 쿠키가 섞일 수 있습니다. 차이는 [쿠키 저장소와 범위](../concepts/storage#조회-결과와-request-header의-차이)에, 전체 메서드는 [Cookie 헤더와 응답 쿠키](../reference/requests)에 있습니다.

## HTTP 클라이언트와 함께 쓰기 {#http-client와-연결}

axios 같은 다른 클라이언트에서는 [요청마다 넘기는 headers 옵션](https://axios-http.com/docs/req_config)에 같은 값을 넣으세요.
다른 요청은 호스트와 path가 다를 수 있으므로 전역 기본값으로 설정하지 마세요.

Nitro Cookies는 HTTP 클라이언트와 쿠키를 공유하거나 클라이언트가 받은 쿠키를 저장하지 않습니다. 클라이언트의 credentials, 리디렉션, 쿠키 설정도 바꾸지 않습니다. 클라이언트가 쿠키를 직접 붙이거나 저장하는지는 쓰고 있는 버전의 문서에서 확인하세요.

WebView에서 로그인한다면 [WebView의 쿠키 저장소 쓰기](./webviews)를 참고하세요.
로그아웃할 때 [로그인 쿠키만 삭제](./scoped-deletion#targeted-logout)하려면 로그인에 쓴 저장소와 쿠키의 이름, domain, path를 기억해 두세요.
