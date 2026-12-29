---
description: "쿠키가 없거나, 쓴 값이 보이지 않거나, 네이티브 모듈을 불러오지 못하는 이유를 찾습니다."
---

# 문제 해결 {#트러블슈팅}

아래에서 증상에 맞는 항목을 찾으세요. 플랫폼마다 어떤 메서드를 쓸 수 있는지는 [플랫폼 지원 표](../reference/platforms)에 있습니다.

## 메서드를 호출하기 전에 import가 실패할 때

네이티브 모듈은 Nitro Cookies를 import할 때 만들어집니다. 앱에 이 모듈이 없으면 import부터 실패할 수 있고, 이때 난 오류에는 라이브러리의 [오류 코드](../reference/errors)가 붙지 않습니다.

1. Nitro Cookies와, 버전이 맞는 Nitro Modules를 함께 설치하세요.
2. iOS와 tvOS에서는 Pod를 설치하세요. 그다음 네이티브 앱을 다시 빌드하고 실행하세요.
3. Expo에서는 두 네이티브 패키지가 들어 있는 개발 빌드를 쓰세요. Expo Go에서는 이 모듈을 불러올 수 없습니다.
4. Jest에서는 Nitro Cookies를 import하기 전에 네이티브 런타임을 mock하세요. 방법은 저장소의 [테스트 안내](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/CONTRIBUTING.md)에 있습니다.

Metro에서 새로 고쳐도 네이티브 모듈은 추가되지 않습니다. 자세한 절차는 [설치](../start/installation)를 참고하세요.

## 문서에 있는 메서드를 찾을 수 없을 때

설치한 버전이 이 문서보다 오래됐을 수 있습니다. [릴리스 이력](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases)과 비교해 보세요.
목록 메서드와 `clearCookie`, 오류 코드는 1.3.0부터 쓸 수 있습니다. 그 전 버전을 쓴다면 [버전을 올리고](../start/installation#문서-버전-확인) 네이티브 앱을 다시 빌드하세요.

## Android에서 WEBVIEW_UNAVAILABLE이 발생할 때

Android에서는 앱에 WebView 화면이 없더라도 WebView provider가 쿠키를 보관합니다.
기기에 provider가 설치되어 있고 켜져 있는지, 업데이트 중은 아닌지 확인하세요.
앱에서 `WEBVIEW_UNAVAILABLE`을 처리해 쿠키를 저장할 수 없다고 사용자에게 알려 주세요.

일부 Android TV 기기에는 provider가 없어서 쿠키를 저장할 수 없습니다. 오류 코드는 [오류](../reference/errors)에서 확인하세요.

## 저장은 성공했는데 바로 조회하면 비어 있을 때

Android에서 1.3.9 이하를 쓰면 쿠키가 거절돼도 `true`가 반환되므로 저장된 값을 다시 읽어 확인하세요. 개발 버전에서는 `await set()`의 결과를 확인하세요. CookieManager가 쿠키를 거절하면 `false`입니다.
`setSync`와 `setManySync`는 거절된 쿠키를 알려 주지 못합니다. 비동기 메서드를 쓰거나, 저장한 뒤 다시 읽어서 확인하세요.

다음도 확인하세요.

- URL이 `http://`나 `https://`로 시작하고 호스트와 path가 맞는지 확인하세요. Secure 쿠키에는 HTTPS가 필요합니다.
- iOS에서는 저장한 곳에서 읽으세요. `useWebKit`을 받는 비동기 메서드에서 이 인자로 WebKit의 기본 저장소를 고를 수 있습니다.
- iOS와 tvOS의 `setFromResponse`는 언제나 공유 저장소에 저장합니다. WebKit 저장소에는 저장할 수 없습니다.
- WebView가 임시(ephemeral) 저장소를 쓰면 이 라이브러리로 접근할 수 없습니다. [WebView가 쓰는 저장소](./webviews#webview-설정-시-확인할-점)를 참고하세요.

iOS나 tvOS에서 `get`에는 있는 쿠키가 요청 헤더에 없다면 path, 만료 시각, `secure` 설정과 [domain 앞의 점](../concepts/storage#leading-dot)을 확인하세요. `get`은 이 점을 떼고 돌려주므로 점이 있는지는 `getList`로 확인하세요.

`httpOnly`를 켜도 이 라이브러리로는 쿠키를 읽을 수 있습니다. 웹 페이지의 JavaScript가 `document.cookie`로 읽는 것만 막습니다.

자세한 동작은 [쿠키 저장](../reference/writing)과 [쿠키 저장소와 범위](../concepts/storage)를 참고하세요.

## get에 쿠키가 안 보이거나 삭제한 뒤에도 남아 있을 때 {#dictionary에-쿠키가-안-보이거나-삭제-후에도-남아-있을-때}

`get`은 이름을 키로 쓰는 객체를 반환하므로 이름마다 쿠키 하나만 보입니다. 모두 보려면 `getList`를 쓰세요.
Android의 목록에는 이름과 값만 있습니다. domain, path, `secure` 같은 설정은 알 수 없으므로 쿠키를 저장할 때 쓴 값을 보관하세요.

Android의 `clearByName`은 넘긴 URL로 보내는 쿠키만 지웁니다. 쿠키의 path까지 넣은 URL을 쓰고, Secure 쿠키에는 HTTPS를 쓰세요.
iOS에서는 쿠키가 있는 저장소를 고르세요. 여러 쿠키 중 하나만 지우려면 저장할 때 쓴 `name`, `domain`, `path`를 `clearCookie`에 넘기세요.
자세한 방법은 [쿠키 하나만 삭제하기](./scoped-deletion)를 참고하세요.

## 직접 보낸 요청에 예상과 다른 쿠키가 포함될 때

요청할 URL을 path까지 정확히 `getCookieHeader`에 넘겨 헤더를 만드세요.
`get`이나 `getList`의 값을 이어 붙이지 마세요. iOS와 tvOS에서는 요청에 보내면 안 되는 쿠키가 섞일 수 있습니다.
URL이 바뀌면 헤더를 다시 만드세요. HTTP 클라이언트가 쿠키를 직접 붙이거나 리디렉션을 따라갈 수도 있으므로 클라이언트의 설정도 확인하세요.
예제는 [요청 헤더 보내기](./request-headers)에 있습니다.

## 재현 가능한 문제 보고

라이브러리 버전(또는 소스 커밋), React Native와 Nitro 버전, OS와 기기, URL의 형태, 고른 저장소, 실패한 메서드를 함께 알려 주세요.
Android라면 WebView provider의 상태도 적어 주세요. 재현할 때는 예제용 쿠키를 쓰고 로그에서 인증 토큰을 지우세요.
최소 재현 코드와 함께 [GitHub Issues](https://github.com/l2hyunwoo/react-native-nitro-cookies/issues)에 이슈를 열어 주세요.
