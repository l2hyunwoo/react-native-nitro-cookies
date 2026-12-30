---
description: "react-native-nitro-cookies와 Nitro Modules를 설치하고, iOS를 CocoaPods로 연결하고, 앱을 다시 빌드합니다."
---

# 설치

이미 있는 React Native 앱에 Nitro Cookies와 Nitro Modules를 설치한 뒤 앱을 다시 빌드합니다.

## 요구 사항 {#requirements}

- `react-native-nitro-modules >=0.35.0 <1.0.0`이 필요합니다. 설치할 Nitro 버전이 앱의 React Native 버전과 맞는지 확인하세요. 저장소에서 테스트하는 버전은 [플랫폼 지원](../reference/platforms#repository-configurations)에 있습니다.
- iOS 앱은 CocoaPods를 써야 합니다. iOS deployment target은 React Native를 따릅니다.
- Android는 API 24 이상이어야 하고, 앱에서 더 높은 최소 버전을 정했다면 그 버전을 따릅니다. 앱에 WebView 화면이 없더라도 기기에는 Android System WebView 같은 WebView provider가 정상적으로 동작하고 있어야 합니다.

## 패키지 설치

::: code-group

```sh [npm]
npm install react-native-nitro-cookies react-native-nitro-modules
```

```sh [yarn]
yarn add react-native-nitro-cookies react-native-nitro-modules
```

```sh [pnpm]
pnpm add react-native-nitro-cookies react-native-nitro-modules
```

:::

## iOS {#ios}

**iOS에는 CocoaPods가 필요합니다.** `react-native-nitro-modules` 0.x에 `Package.swift`가 없어서 1.x는 Swift Package Manager(SPM)를 지원하지 않습니다.

React Native 0.89로 새 앱을 만들면 기본으로 SPM을 씁니다. 다음 명령으로 CocoaPods를 쓰는 앱을 만드세요.

```sh
npx @react-native-community/cli init MyApp --skip-spm
```

이미 SPM을 쓰는 앱은 앱 폴더에서 다음 명령을 실행해 CocoaPods로 바꿉니다.

```sh
npx react-native spm deinit
```

그다음 앱의 `ios/` 폴더에서 Pod를 설치하세요.

```sh
bundle exec pod install
```

Bundler를 쓰지 않는 프로젝트라면 `pod install`을 실행하세요.

## Android {#android}

라이브러리는 자동으로 연결되므로(autolinking) 앱을 다시 빌드하고 실행하기만 하면 됩니다.

## Expo {#expo-프로젝트}

개발 빌드(development build)를 쓰세요. Expo Go에는 이 모듈이 없습니다. 이미 있는 앱에 설치하는 방법과 작은 시험용 앱을 만드는 방법은 [Expo 개발 빌드](./expo-development-build)에 있습니다.

## 네이티브 앱 다시 빌드 {#native-앱-다시-빌드}

앱을 다시 빌드하고 실행하세요. 네이티브 모듈은 앱을 빌드할 때 들어가므로 Metro에서 새로 고치기만 해서는 쓸 수 없습니다.

이제 [첫 쿠키를 저장하고 읽어](./first-cookie) 라이브러리가 동작하는지 확인하세요. 실패하면 [문제 해결](../guides/troubleshooting)을 참고하세요.

## 이전 버전에서 올리기 {#문서-버전-확인}

이 문서는 Nitro Cookies **1.4.0**을 설명합니다. 이름이 같은 쿠키를 모두 읽는 메서드(`getList`), 쿠키 하나만 골라 삭제하는 메서드(`clearCookie`), 오류 코드(`CookieErrorCode`)는 1.3.0부터 쓸 수 있습니다.

1.2.1 이하를 쓰고 있다면 버전을 올리고 네이티브 앱을 다시 빌드하세요. iOS와 tvOS의 요청 헤더, tvOS 지원, Android의 WebView 오류가 어떻게 바뀌었는지는 [1.3.0 릴리스 노트](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases/tag/v1.3.0)에 있습니다.

## 코딩 에이전트 {#coding-agents}

1.3.9 다음 버전부터 `check` 명령과 설치한 버전에 맞는 [스킬](https://agentskills.io)이 들어 있습니다. 라이브러리를 쓸 때와 쓰지 말아야 할 때, 자주 하는 실수, 옮기는 방법을 담았습니다. 에이전트는 `node_modules` 안을 찾아보지 않으므로 프로젝트에 연결하세요.

```sh
npx skills sync
```

모든 의존 패키지의 스킬을 `.agents/skills`에 연결합니다. 쓰기 전에 내용을 확인하세요. 패키지를 추가하면 다시 실행하세요.

## 소스에서 예제 실행

저장소의 예제 앱에서도 API를 시험해 볼 수 있습니다.

```sh
git clone https://github.com/l2hyunwoo/react-native-nitro-cookies.git
cd react-native-nitro-cookies
git checkout v1.4.0
corepack enable
yarn install --immutable
yarn nitrogen
```

실행하기 전에 예제 앱의 네이티브 빌드 설정을 마치세요. 이 명령은 라이브러리 자체를 고칠 때 씁니다. 앱에서 라이브러리를 쓰려면 위의 방법대로 npm에서 설치하세요.
