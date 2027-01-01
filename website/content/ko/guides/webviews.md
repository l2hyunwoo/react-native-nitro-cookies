# WebView cookie store 사용하기

iOS에서 기본 WebKit cookie store에 접근하려면 `useWebKit` 인자에 `true`를 전달하세요.
Android에서는 CookieManager가 쿠키를 거부하면 `set`이 `false`를 반환합니다. `await`로 결과를 기다린 뒤 `true`일 때만 WebView에서 페이지를 여세요.

```ts
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com";
const accepted = await NitroCookies.set(
  url,
  {
    name: "session",
    value: "server-issued-token",
    secure: true,
    path: "/",
  },
  true,
);

if (!accepted) throw new Error("Cookie rejected");
const cookies = await NitroCookies.get(url, true);
```

WebKit cookie store를 선택하는 `useWebKit`은 `set`의 세 번째 인자, `get`의 두 번째 인자입니다. 생략하면 Apple shared cookie store를 사용합니다.
로그인 쿠키를 읽고 저장하고 삭제할 때는 같은 cookie store를 사용하세요.

이 예제를 사용하려면 `react-native-webview`를 별도로 설치하세요. `set`의 결과가 `false`이거나 Promise가 거부되면 현재 요청에만 오류를 표시하고 WebView를 열지 않습니다.

토큰이 바뀌면 React는 새 `SessionPage`를 마운트하고 대기 상태에서 시작합니다. 토큰이 바뀌거나 컴포넌트가 마운트 해제되면 `current`로 이전 요청의 결과를 무시합니다. 이 검사만으로는 이미 시작한 네이티브 쓰기를 취소하거나 쓰기 순서를 보장할 수 없습니다. 같은 세션 쿠키를 저장할 때는 모두 하나의 대기열을 거치도록 하세요. 대기열은 컴포넌트 밖에 두므로 다시 마운트해도 유지됩니다. `sessionWrites`는 이전 `set()`의 Promise가 이행되거나 거부된 뒤에만 다음 요청을 시작합니다.

iOS에서 `WEBKIT_TIMEOUT`이 발생하면 Promise는 거부되지만 네이티브 쓰기는 취소되지 않습니다. 시간 초과 후에는 대기열을 사용해도 WebKit이 쿠키를 실제로 저장하는지, 네이티브 쓰기가 요청 순서대로 끝나는지 보장할 수 없습니다.

```tsx
import { useEffect, useState } from "react";
import { Text } from "react-native";
import { WebView } from "react-native-webview";
import NitroCookies from "@nitro-cookies/react-native";

const url = "https://example.com";
let sessionWrites = Promise.resolve();

export function AccountPage({ token }: { token: string }) {
  return <SessionPage key={token} token={token} />;
}

function SessionPage({ token }: { token: string }) {
  const [status, setStatus] = useState<"pending" | "ready" | "failed">("pending");

  useEffect(() => {
    let current = true;
    sessionWrites = sessionWrites.then(async () => {
      if (!current) return;
      try {
        const accepted = await NitroCookies.set(
          url,
          { name: "session", value: token, secure: true, path: "/" },
          true,
        );
        if (current) setStatus(accepted ? "ready" : "failed");
      } catch {
        if (current) setStatus("failed");
      }
    });
    return () => {
      current = false;
    };
  }, [token]);

  if (status === "failed") return <Text>Could not save the login cookie.</Text>;
  if (status !== "ready") return null;
  return <WebView source={{ uri: url }} style={{ flex: 1 }} />;
}
```

## WebView 설정 시 확인할 점

이 패키지는 쿠키를 관리합니다. WebView를 생성하거나 설정하지 않으며, store 사이에서 쿠키를 복사하거나 ephemeral WKWebsiteDataStore에 접근하는 기능도 제공하지 않습니다.
사용 중인 WebView 라이브러리에서 data store와 쿠키 옵션을 별도로 설정하세요.
Sync 메서드로는 WebKit cookie store에 접근할 수 없습니다.

## 페이지가 이미 읽은 쿠키 바꾸기

iOS에서 페이지가 `document.cookie`로 이미 읽은 쿠키를 `httpOnly` 쿠키로 바꾸면, 새로 고침한 뒤에도 그 페이지에 이전 값이 보일 수 있습니다. 새 값은 보이지 않습니다.
서버에서 새 값을 발급하고 이전 값을 무효로 한 뒤 새 WebView를 여세요.

## Android와 TV

Android에서는 항상 CookieManager를 사용합니다. `useWebKit` 인자로 Android의 다른 cookie store를 선택할 수는 없습니다.
WebView provider가 없거나, 비활성 상태이거나, 업데이트 중이면 cookie store 작업이 `WEBVIEW_UNAVAILABLE`로 실패할 수 있습니다.
일부 Android TV 기기에는 WebView provider가 없습니다. 이 오류를 감지해도 대체 cookie store를 제공하지는 않습니다.

tvOS는 shared cookie store를 지원하지만, 이 라이브러리에는 tvOS용 WebKit 구현이 없습니다.
`useWebKit: true`를 요청하면 `WEBKIT_UNAVAILABLE`로 실패합니다. tvOS에서는 기본 cookie store를 사용하세요.

여러 플랫폼에서 같은 코드를 사용하려면 먼저 [플랫폼 지원](../reference/platforms)을 확인하세요.
