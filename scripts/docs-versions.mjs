// Compares versions written in the docs with the manifests. `--write` updates the docs instead.
// Text about past versions ("Added in 1.3.0") is not listed here and stays as written.
import { readFileSync, writeFileSync } from "node:fs";

const root = new URL("../", import.meta.url);
const read = (path) => readFileSync(new URL(path, root), "utf8");
const library = JSON.parse(read("package/package.json"));
const example = JSON.parse(read("example/package.json")).dependencies;
const ios = JSON.parse(read(".github/fixtures/ios/package.json")).dependencies;
const tvos = JSON.parse(
  read(".github/fixtures/tvos/package.json"),
).dependencies;

const values = {
  version: library.version,
  nitroPeer: library.peerDependencies["react-native-nitro-modules"],
  reactNativePeer: library.peerDependencies["react-native"],
  nitroDev: library.devDependencies["react-native-nitro-modules"],
  nitrogenDev: library.devDependencies.nitrogen,
  exampleReactNative: example["react-native"],
  exampleNitro: example["react-native-nitro-modules"],
  exampleWebView: example["react-native-webview"],
  iosReactNative: ios["react-native"],
  iosNitro: ios["react-native-nitro-modules"],
  tvosReactNative: tvos["react-native"].replace("npm:react-native-tvos@", ""),
  tvosNitro: tvos["react-native-nitro-modules"],
};

const nitroPeer = "`react-native-nitro-modules {nitroPeer}`";
const installation = [
  "Nitro Cookies **{version}**",
  nitroPeer,
  "git checkout v{version}\n",
];
const expo = ["react-native-nitro-cookies@{version} \\"];
const platforms = [
  nitroPeer,
  "`react-native: {reactNativePeer}`",
  "| `{exampleReactNative}` | `{exampleNitro}` | `react-native-webview {exampleWebView}`",
  "| iOS native fixture | `{iosReactNative}` | `{iosNitro}` |",
  "| `react-native-tvos {tvosReactNative}` | `{tvosNitro}` |",
];
const docs = {
  "README.md": ["documentation covers {version},", nitroPeer],
  "AGENTS.md": [
    "Nitro Modules {nitroDev} and Nitrogen {nitrogenDev};",
    "Nitro peer range is `{nitroPeer}`",
  ],
  "example/README.md": [
    "iOS fixture pins React Native `{iosReactNative}`",
    "pins `react-native-tvos` `{tvosReactNative}`",
    "Both pin Nitro Modules `{iosNitro}`",
    "Both pin Nitro Modules `{tvosNitro}`",
  ],
  "website/content/index.md": [">VERSION {version} DOCUMENTATION <"],
  "website/content/ko/index.md": [">{version} 문서 <"],
  "website/content/start/installation.md": [
    ...installation,
    "Nitro Cookies {version} requires",
  ],
  "website/content/ko/start/installation.md": [
    ...installation,
    "Nitro Cookies {version}에는",
  ],
  "website/content/start/expo-development-build.md": expo,
  "website/content/ko/start/expo-development-build.md": expo,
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
