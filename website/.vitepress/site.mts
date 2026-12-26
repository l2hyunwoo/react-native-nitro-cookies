// Site-specific values. Everything else in .vitepress is shared by the Nitro library sites.
export const name = "Nitro Cookies";
export const repository =
  "https://github.com/l2hyunwoo/react-native-nitro-cookies";
export const siteUrl =
  "https://l2hyunwoo.github.io/react-native-nitro-cookies/";
/** Folders, relative to this project. */
export const content = "content";
export const output = ".vitepress/dist";
/** Uses the default heading anchors of VitePress. */
export const anchor = undefined;
/** True on the branch that builds the docs for the next major version. */
export const prerelease = false;
// This project does not install the Node.js types.
declare const process: { env: Record<string, string | undefined> };
/** The deploy workflow sets NEXT_DOCS when it also publishes the prerelease docs. */
export const versions = [
  { name: "1.x", url: siteUrl },
  ...(process.env.NEXT_DOCS === "true"
    ? [{ name: "2.x (next)", url: `${siteUrl}next/` }]
    : []),
];
export const editPattern = `${repository}/edit/main/website/content/:path`;
export const description = {
  en: "Read, write, and delete native HTTP cookies in React Native with Nitro Modules.",
  ko: "Nitro Modules로 React Native에서 네이티브 HTTP 쿠키를 읽고, 쓰고, 삭제합니다.",
};
export const nav = {
  docs: "start/installation",
  reference: "reference/",
};

type Page = readonly [english: string, korean: string, path: string];
type Group = readonly [english: string, korean: string, pages: readonly Page[]];

export const groups: readonly Group[] = [
  [
    "Get started",
    "시작하기",
    [
      ["Installation", "설치", "start/installation"],
      [
        "Expo development build",
        "Expo development build",
        "start/expo-development-build",
      ],
      ["Your first cookie", "첫 쿠키 저장하기", "start/first-cookie"],
    ],
  ],
  [
    "Understand cookies",
    "쿠키 이해하기",
    [["Stores and scope", "Cookie store와 scope", "concepts/storage"]],
  ],
  [
    "Guides",
    "가이드",
    [
      [
        "Send request headers",
        "Request header 보내기",
        "guides/request-headers",
      ],
      [
        "Use a WebView store",
        "WebView cookie store 사용하기",
        "guides/webviews",
      ],
      [
        "Delete one cookie scope",
        "Scope를 지정해 쿠키 삭제",
        "guides/scoped-deletion",
      ],
      ["Migrate an existing app", "기존 앱 마이그레이션", "guides/migration"],
      ["Troubleshoot cookies", "트러블슈팅", "guides/troubleshooting"],
    ],
  ],
  [
    "Reference",
    "API Reference",
    [
      ["API overview", "API 개요", "reference/"],
      ["Read cookies", "쿠키 조회", "reference/reading"],
      ["Write cookies", "쿠키 저장", "reference/writing"],
      [
        "Headers and responses",
        "Cookie header와 응답 쿠키",
        "reference/requests",
      ],
      ["Delete cookies", "쿠키 삭제", "reference/deletion"],
      [
        "Persistence and sessions",
        "Session cookie와 디스크 저장",
        "reference/lifecycle",
      ],
      ["Types", "Types", "reference/types"],
      ["Errors", "Errors", "reference/errors"],
      ["Platform support", "플랫폼 지원", "reference/platforms"],
    ],
  ],
];
