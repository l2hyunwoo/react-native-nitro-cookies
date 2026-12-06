# @nitro-cookies/nitro-ui

HTTP cookie management for NitroUI apps, built with Nitro. This package has the same API as `@nitro-cookies/react-native`.

> [!NOTE]
> This is a **2.x prerelease**, published under the `next` dist-tag. It requires `nitro-core` `1.0.0-alpha.nightly.137.gd4793c40b8b8`, NitroUI (`nitro-ui-core` 0.3.x), iOS 16 or later, and Android API 26 or later.

## Installation

```sh
bun add @nitro-cookies/nitro-ui@next
```

`nitro-ui prepare` links the module because its `nitro.json` declares the `bare` environment. `bun install`, `bun run ios`, and `bun run android` run that step. Rebuild the native app after you add the package.

## Usage

```typescript
import NitroCookies from "@nitro-cookies/nitro-ui";

await NitroCookies.set("https://example.com", { name: "session", value: "abc" });
const cookies = await NitroCookies.get("https://example.com");
```

On Android, cookie storage requires an installed, enabled WebView provider, even without a visible WebView. `clearAll()` clears the entire selected store, including other domains.

## Documentation

- [Repository README](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/v2/README.md)
- [Documentation site](https://l2hyunwoo.github.io/react-native-nitro-cookies/)
- [Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases)

## License

MIT
