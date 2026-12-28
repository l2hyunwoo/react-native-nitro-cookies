# 쿠키 저장소와 범위(scope) {#cookie-store와-scope}

쿠키를 찾거나 삭제하려면 두 가지를 알아야 합니다. 어느 저장소에 있는지, 그리고 어떤 domain과 path에 속하는지입니다. domain과 path를 묶어 쿠키의 범위(scope)라고 합니다. 이름이 같은 쿠키가 여러 개 있을 수 있으므로 이름만으로는 쿠키 하나를 가리킬 수 없습니다.

## 저장소 고르기 {#cookie-store-선택}

| 플랫폼  | 기본 저장소                    | `useWebKit: true`                              |
| ------- | ------------------------------ | ---------------------------------------------- |
| iOS     | `HTTPCookieStorage.shared`     | `WKWebsiteDataStore.default().httpCookieStore` |
| tvOS    | `HTTPCookieStorage.shared`     | `WEBKIT_UNAVAILABLE`로 거부됨                  |
| Android | `android.webkit.CookieManager` | 같은 CookieManager를 쓰므로 효과 없음          |

이 문서에서는 iOS의 두 저장소를 공유 저장소와 WebKit 저장소라고 부릅니다. React Native에 들어 있는 `fetch`는 기본 저장소를 쓰고, iOS의 [WebView](../guides/webviews)는 보통 WebKit 저장소를 씁니다.

한 저장소에 넣은 쿠키가 다른 저장소에 저절로 나타나지는 않습니다. 동기 메서드는 언제나 기본 저장소를 쓰므로 WebKit 저장소에는 비동기 메서드를 쓰세요. 저장소는 메서드를 호출할 때마다 고릅니다. HTTP 클라이언트나 WebView가 쓰는 저장소가 함께 바뀌지는 않습니다.

임시(ephemeral) WKWebView는 저장소를 따로 만들기 때문에 이 라이브러리로 접근할 수 없습니다.

## 이름, domain, path {#name-domain-path로-쿠키-구분}

이름이 같아도 domain이나 path가 다르면 서로 다른 쿠키입니다. 예를 들어 다음 쿠키는 모두 함께 있을 수 있습니다.

| 이름      | Domain            | Path     | 보내는 곳                                         |
| --------- | ----------------- | -------- | ------------------------------------------------- |
| `session` | `api.example.com` | `/`      | `api.example.com`의 모든 경로                     |
| `session` | `api.example.com` | `/admin` | `/admin`과 그 아래 경로                           |
| `session` | `.example.com`    | `/`      | `example.com`과 하위 도메인의 모든 경로           |

한 호스트에만 보내는 쿠키를 host-only 쿠키라고 합니다. iOS와 tvOS가 반환하는 목록에서 `domain` 앞에 점이 있으면 하위 도메인에도 보내는 쿠키이고, 점이 없으면 host-only 쿠키입니다.

### 저장할 domain 정하기 {#leading-dot}

같은 `domain`을 넣어도 플랫폼마다 결과가 다를 수 있습니다. `httpOnly`를 켜지 않은 쿠키는 다음과 같습니다.

| `set`에 넣은 `domain` | iOS, tvOS                                                              | Android                       |
| --------------------- | ---------------------------------------------------------------------- | ----------------------------- |
| `.example.com`        | `example.com`과 하위 도메인                                            | `example.com`과 하위 도메인   |
| `example.com`         | `example.com`에만 보냄                                                 | `example.com`과 하위 도메인   |
| 넣지 않음             | URL의 호스트에만 보냄                                                  | URL의 호스트와 하위 도메인    |

하위 도메인에서도 쿠키를 써야 한다면 `.example.com`처럼 앞에 점을 붙이세요. 예를 들어 `https://api.example.com`에 domain을 `example.com`으로 적고 `httpOnly` 없이 저장하면, iOS와 tvOS에서는 `get`에 보이지만 그 URL의 `getCookieHeader`에는 들어가지 않습니다.

iOS와 tvOS에 어떤 domain으로 저장됐는지는 저장한 뒤 `getList`로 볼 수 있습니다. [쿠키를 삭제할 때](../guides/scoped-deletion)도 같은 값을 쓰세요.

### 이름이 같은 쿠키 읽기 {#read-cookies-that-share-a-name}

`getList`는 이름이 같은 쿠키까지 모두 반환합니다. `get`은 이름을 키로 쓰는 객체를 반환하므로 이름마다 마지막에 나온 쿠키 하나만 남습니다. 결과가 나온 순서를 보고 어떤 쿠키를 쓸지 정하지 마세요.

Android 시스템은 그 URL에 보낼 쿠키의 이름과 값만 알려 줍니다. 그래서 목록에는 `domain`과 `path`가 없습니다. `get`은 `domain`에 URL의 호스트를, `path`에 `/`를 채워 넣는데, 쿠키를 저장할 때 쓴 값과 다를 수 있습니다.

## 조회 결과와 요청 헤더의 차이 {#조회-결과와-request-header의-차이}

iOS와 tvOS에서 `get`과 `getList`는 domain만 보고 쿠키를 고릅니다. 그래서 다른 path의 쿠키, 만료된 쿠키, `http://` URL에는 보내지 않는 `secure` 쿠키처럼 실제 요청에는 들어가지 않을 쿠키도 나올 수 있습니다. `getCookieHeader`는 이 조건을 모두 확인합니다.
Android에서는 두 경우 모두 CookieManager가 URL에 맞는 쿠키를 고릅니다.

쿠키를 보내려면 [`getCookieHeader`](../guides/request-headers)를 쓰세요. 어떤 쿠키가 있는지 보거나 [하나만 삭제](../guides/scoped-deletion)하려면 `getList`를 쓰세요.

## Secure와 HttpOnly

`secure` 쿠키는 HTTPS 요청에만 보냅니다. `httpOnly` 쿠키는 웹 페이지의 JavaScript가 읽을 수 없지만, React Native 코드에서는 이 라이브러리로 읽을 수 있습니다.
두 설정 모두 쿠키를 암호화하거나 보안 저장소로 옮기지 않습니다. 인증 값은 로그나 진단 데이터에 남기지 마세요.
