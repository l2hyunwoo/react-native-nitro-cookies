// Compares versions written in the docs with the manifests. `--write` updates the docs instead.
// Text about 1.x or past versions ("Added in 1.3.0") is not listed here and stays as written.
import { readFileSync, writeFileSync } from "node:fs";

const root = new URL("../", import.meta.url);
const read = (path) => readFileSync(new URL(path, root), "utf8");
const manifest = (path) => JSON.parse(read(path));
const library = manifest("packages/react-native/package.json");
const nitroUi = manifest("packages/nitro-ui/package.json");
const example = manifest("example/package.json").dependencies;
const nitroUiExample = manifest("example-nitro-ui/package.json").dependencies;
const ios = manifest(".github/fixtures/ios/package.json").dependencies;
const tvos = manifest(".github/fixtures/tvos/package.json").dependencies;

const values = {
  nitroPeer: library.peerDependencies["react-native-nitro-modules"],
  corePeer: library.peerDependencies["nitro-core"],
  // The docs write the ">=0.88.0" range as "0.88 or later".
  reactNativePeer: library.peerDependencies["react-native"].replace(
    /^>=(\d+\.\d+)\.0$/,
    "$1",
  ),
  nitroUiCore: nitroUi.dependencies["nitro-core"],
  // The docs name the minor version of NitroUI that the example builds with.
  nitroUiHost: nitroUiExample["nitro-ui-core"].replace(/\.\d+$/, ".x"),
  nitroDev: library.devDependencies["react-native-nitro-modules"],
  nitrogenDev: library.devDependencies.nitrogen,
  exampleReactNative: example["react-native"],
  exampleNitro: example["react-native-nitro-modules"],
  // The example patches this package: "patch:react-native-webview@npm%3A13.16.1#...".
  exampleWebView: example["react-native-webview"].replace(
    /^patch:.*?@npm%3A([^#]+)#.*$/,
    "$1",
  ),
  iosReactNative: ios["react-native"],
  iosNitro: ios["react-native-nitro-modules"],
  tvosReactNative: tvos["react-native"].replace("npm:react-native-tvos@", ""),
  tvosNitro: tvos["react-native-nitro-modules"],
};

const install =
  "react-native-nitro-modules@{nitroPeer} nitro-core@{corePeer}\n";
const nitroUiRow =
  "(`nitro-ui-core` {nitroUiHost}) | `nitro-core` `{nitroUiCore}` |";
const english = [
  install,
  nitroUiRow,
  "| React Native {reactNativePeer} or later |",
  "| `react-native-nitro-modules` and `nitro-core` `{nitroPeer}` |",
  "| `react-native-nitro-modules` and `nitro-core` `{corePeer}` |",
];
const korean = [
  install,
  nitroUiRow,
  "| React Native {reactNativePeer} 이상 |",
  "| `react-native-nitro-modules`, `nitro-core` `{nitroPeer}` |",
  "| `react-native-nitro-modules`, `nitro-core` `{corePeer}` |",
];
const platforms = [
  "| `{exampleReactNative}` | `{exampleNitro}` | `react-native-webview {exampleWebView}`",
  "| iOS native fixture | `{iosReactNative}` | `{iosNitro}` |",
  "| `react-native-tvos {tvosReactNative}` | `{tvosNitro}` |",
];
const docs = {
  "README.md": english,
  "README-ko.md": korean,
  "AGENTS.md": [
    "Nitro Modules `{nitroDev}` and Nitrogen `{nitrogenDev}`;",
    "Nitro peer version is `{nitroPeer}`",
  ],
  "packages/nitro-ui/README.md": [
    "It requires `nitro-core` `{nitroUiCore}`, NitroUI (`nitro-ui-core` {nitroUiHost}),",
  ],
  "example/README.md": [
    "iOS fixture pins React Native `{iosReactNative}`",
    "pins `react-native-tvos` `{tvosReactNative}`",
    "Both pin Nitro Modules `{iosNitro}`",
    "Both pin Nitro Modules `{tvosNitro}`",
  ],
  "website/content/start/v2-prerelease.md": english,
  "website/content/ko/start/v2-prerelease.md": korean,
  "website/content/reference/platforms.md": [
    ...platforms,
    "| Example dependencies | `{exampleNitro}` |",
  ],
  "website/content/ko/reference/platforms.md": [
    ...platforms,
    "| 예제 앱의 dependency 사용 | `{exampleNitro}` |",
  ],
};

const problems = [];
for (const [path, templates] of Object.entries(docs)) {
  const original = read(path);
  let text = original;
  for (const template of templates) {
    // Odd parts are value names; the text around them must match, with any table padding.
    const parts = template.split(/\{(\w+)\}/);
    const pattern = parts
      .map((part, i) =>
        i % 2
          ? "[^`|\\n]+?"
          : `(${part.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replaceAll(" ", " +")})`,
      )
      .join("");
    let found = false;
    text = text.replace(new RegExp(pattern, "g"), (match, ...groups) => {
      found = true;
      const updated = parts
        .map((part, i) => (i % 2 ? values[part] : groups[i / 2]))
        .join("");
      if (updated !== match)
        problems.push(
          `${path}: "${match.trim()}" should be "${updated.trim()}"`,
        );
      return updated;
    });
    // A reworded sentence must not silently drop its check.
    if (!found) {
      console.error(`${path}: no text matches "${template.trim()}"`);
      process.exitCode = 1;
    }
  }
  if (process.argv.includes("--write") && text !== original)
    writeFileSync(new URL(path, root), text);
}

if (process.argv.includes("--write")) {
  console.log(`Updated ${problems.length} documented versions.`);
} else if (problems.length) {
  console.error(problems.join("\n"));
  console.error("Run `node scripts/docs-versions.mjs --write` to update them.");
  process.exitCode = 1;
} else if (!process.exitCode) {
  console.log("Documented versions match the manifests.");
}
