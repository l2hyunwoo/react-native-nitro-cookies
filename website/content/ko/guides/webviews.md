---
description: "iOS의 기본 WebKit 쿠키 저장소를 읽고 써서 로그인 쿠키를 WebView와 함께 씁니다."
---

# WebView의 쿠키 저장소 쓰기 {#webview-cookie-store-사용하기}

WebView의 페이지에 로그인된 상태로 들어가려면, WebView가 읽는 저장소에 로그인 쿠키를 저장한 뒤 페이지를 여세요.

iOS의 WebView는 보통 이 라이브러리의 기본 저장소가 아니라 WebKit의 기본 저장소를 읽습니다. 이 저장소를 쓰려면 `true`를 넘기세요.

```ts
import NitroCookies from "react-native-nitro-cookies";

const url = "https://example.com";
await NitroCookies.set(
  url,
  {
    name: "session",
    value: "server-issued-token",
    secure: true,
    path: "/",
  },
  true,
);

const cookies = await NitroCookies.get(url, true);
```

이 인자가 `useWebKit`입니다. `set`에서는 세 번째, `get`에서는 두 번째 인자입니다. 넣지 않으면 iOS에서는 공유 저장소를 씁니다.
로그인 쿠키를 읽고 쓰고 삭제할 때는 매번 같은 저장소를 쓰세요. 동기 메서드로는 WebKit 저장소를 쓸 수 없습니다.

## 저장이 끝난 뒤 페이지 열기 {#open-the-page-after-the-write}

이 예제는 따로 설치하는 `react-native-webview`를 씁니다. 지금 토큰으로 `set`이 성공한 다음에 WebView를 보여 줍니다.

```tsx
import { useEffect, useState } from "react";
import { WebView } from "react-native-webview";
import NitroCookies from "react-native-nitro-cookies";

const url = "https://example.com";

export function AccountPage({ token }: { token: string }) {
  // The token whose cookie is written
  const [savedToken, setSavedToken] = useState<string | null>(null);

  useEffect(() => {
    let current = true;
    NitroCookies.set(
      url,
      { name: "session", value: token, secure: true, path: "/" },
      true,
    )
      .then(() => {
        if (current) setSavedToken(token);
      })
      .catch((error) => console.warn("Cookie not saved:", error.code));
    return () => {
      current = false;
      setSavedToken(null);
    };
  }, [token]);

  return savedToken === token ? (
    <WebView source={{ uri: url }} style={{ flex: 1 }} />
  ) : null;
}
```

Android의 `set`은 CookieManager가 쿠키를 받아들였는지 기다리지 않습니다. Android에서 페이지에 이 쿠키가 꼭 필요하다면 WebView를 보여 주기 전에 [다시 읽어서 확인](../start/first-cookie#_2-값-조회)하세요.

## 페이지가 이미 읽은 쿠키 바꾸기 {#replace-a-cookie-that-a-page-has-read}

iOS에서 페이지가 `document.cookie`로 이미 읽은 쿠키를 `httpOnly` 쿠키로 바꾸면, 새로 고침한 뒤에도 그 페이지에 이전 값이 보일 수 있습니다. 새 값은 보이지 않습니다.

서버에서 새 값을 발급하고 이전 값을 무효로 하세요. 서버가 새 값을 앱에 돌려줬다면 그 값을 같은 저장소에 쓰고 `await`로 끝나기를 기다리세요. 그다음 새 WebView를 여세요.

## fetch로 로그인한 쿠키 쓰기 {#use-a-login-from-fetch}

React Native에 들어 있는 `fetch`로 로그인했다면 쿠키는 기본 저장소에 있습니다. iOS에서는 `react-native-webview`의 `sharedCookiesEnabled` prop을 `true`로 설정하세요. 그러면 페이지를 열기 전에 공유 저장소의 쿠키를 WebView로 복사합니다.

Android에서는 `fetch`와 WebView가 CookieManager를 함께 쓰므로 복사할 필요가 없습니다.

## WebView가 쓰는 저장소 {#webview-설정-시-확인할-점}

WebView가 어떤 저장소를 쓸지는 WebView 라이브러리가 정합니다. Nitro Cookies는 WebKit의 기본 저장소에만 접근할 수 있습니다. WebView를 만들거나 설정하지 않으며, 저장소 사이에서 쿠키를 복사하지도 않습니다.

iOS에서 `react-native-webview` 13.16.1은 다음 저장소를 씁니다.

| Props        | 저장소                                                         |
| ------------ | -------------------------------------------------------------- |
| 기본값       | WebKit의 기본 저장소. `useWebKit: true`로 접근할 수 있음       |
| `incognito`  | 임시 저장소. Nitro Cookies로 접근할 수 없음                    |
| `sharedCookiesEnabled`와 `cacheEnabled={false}`를 함께 씀 | 임시 저장소. Nitro Cookies로 접근할 수 없음 |

같은 버전의 Android에서 `incognito`를 켜면 CookieManager의 쿠키를 모두 삭제합니다. Nitro Cookies로 저장한 쿠키도 사라집니다.

다른 WebView 라이브러리를 쓴다면 기본 data store(`WKWebsiteDataStore.default()`)를 쓰는지 그 라이브러리의 문서에서 확인하세요.

## Android와 TV

Android는 언제나 CookieManager를 쓰므로 `useWebKit`은 효과가 없습니다.
WebView provider가 없거나 꺼져 있거나 업데이트 중이면 메서드가 `WEBVIEW_UNAVAILABLE`로 실패할 수 있습니다. 일부 Android TV 기기에는 provider가 없어서 쿠키를 저장할 수 없습니다.

tvOS에서는 공유 저장소만 쓸 수 있습니다. `true`를 넘기면 `WEBKIT_UNAVAILABLE`로 거부되므로 인자를 빼세요.

여러 플랫폼에서 실행하는 앱이라면 [플랫폼 지원](../reference/platforms)을 확인하세요.
