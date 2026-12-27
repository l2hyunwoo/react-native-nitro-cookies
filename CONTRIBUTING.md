# Contributing to Nitro Cookies

Keep contributions focused on one change. Follow the [Code of Conduct](./CODE_OF_CONDUCT.md) in project discussions.

## Setup

Use the Node.js version in [`.nvmrc`](./.nvmrc) and the repository's Yarn 4.18.1 release.
Root Yarn workspaces contain `package/` and `example/`. The documentation site in `website/` is a separate Yarn project.
Use Yarn for repository dependencies. The Publish workflow uses Changesets for versions and npm for registry publication.

For native work, install the [React Native development tools](https://reactnative.dev/docs/set-up-your-environment).
Android requires the Android SDK and JDK 17. Apple development requires macOS and Xcode.
Install the simulator runtimes needed for iOS or tvOS tests.

Clone your fork, then run these commands from the repository root:

```sh
yarn install --immutable
yarn nitrogen
```

The iOS example builds through Swift Package Manager, not CocoaPods. Set up its Swift packages from the repository root, then build it:

```sh
yarn example spm --yes
yarn example build:ios
```

Run Nitrogen after changing a `*.nitro.ts` specification. Run `yarn example spm --yes` again after changing native dependencies or generated bridge files.

The Lefthook dependency installs Git hooks during its install script outside CI.
If install scripts were disabled or hooks are missing, run `yarn lefthook install` from the root.
The hooks lint staged JavaScript and TypeScript files and check commit messages.

## Repository layout

| Path | Purpose |
| --- | --- |
| `package/src/` | Public TypeScript wrapper, types, Nitro specification, and Jest tests |
| `package/ios/NitroCookies.swift` | Apple native implementation |
| `package/android/src/main/java/com/margelo/nitro/nitrocookies/NitroCookies.kt` | Android native implementation |
| `package/android/src/main/cpp/cpp-adapter.cpp` | Android native adapter |
| `package/nitro.json` | Nitrogen configuration |
| `package/nitrogen/generated/` | Generated bridges; regenerate instead of editing |
| `package/lib/` | Builder Bob output; do not edit |
| `example/src/App.tsx` | WebView demo with a cookie inspector |
| `example/src/__tests__/` | Tests that run inside the example through React Native Harness |
| `example/android/app/src/androidTest/` | Android instrumentation tests |
| `.github/fixtures/apple/` | iOS and tvOS native tests, run with `test.sh` |
| `.github/scripts/` | Release workflow tests |
| `website/` | English and Korean documentation, site configuration, and documentation checks |

## Development and validation

Run these commands from the repository root:

```sh
yarn test --runInBand
yarn typecheck
yarn lint
yarn prepare
```

`yarn test` runs the library's Jest wrapper tests. `yarn typecheck` checks the library TypeScript project.
`yarn prepare` runs Builder Bob, which generates Nitro bridges, JavaScript modules, and TypeScript declarations.
It does not build the native example app.

Choose checks that cover the change:

| Change | Minimum validation |
| --- | --- |
| Contributor docs, examples in prose, or site content | Check paths and commands; run site typecheck and build |
| TypeScript wrapper or public types | Jest, library typecheck, lint, and package build; update public JSDoc and documentation |
| Nitro specification or native code | Regenerate bridges; run the checks above and the affected native build, fixture tests, or device harness |
| Example app behavior | Build and run the affected platform; run the relevant harness tests |
| Build, fixture, or CI configuration | Run the affected command or job; record any unavailable tools or devices |

Documentation-only changes do not require every native build or device test.
Jest mocks cannot verify native cookie stores, WebView providers, or platform threading.
See the [example guide](./example/README.md) for native builds, device selection, instrumentation, Apple native tests, and harness commands.

Follow the existing TypeScript, Swift, and Kotlin patterns. Keep public parameters, return values, errors, and platform limits in JSDoc.
For API changes, update the matching English and Korean site pages and example coverage.
Check unsupported-platform behavior against the native implementation and existing tests.
Record the versions and devices you actually tested. Broad peer dependency ranges do not prove compatibility with every React Native version.

## Testing an app with Jest

The library creates its Nitro HybridObject when the module is imported.
Mock `react-native-nitro-modules` before importing the library in tests without a native runtime.
Create the mock object inside the factory to avoid Jest hoisting errors.
This example follows [`package/src/__tests__/index.test.tsx`](./package/src/__tests__/index.test.tsx):

```ts
jest.mock('react-native-nitro-modules', () => {
  const hybrid = { get: jest.fn() };
  return {
    NitroModules: { createHybridObject: jest.fn(() => hybrid) },
    __mockHybrid: hybrid,
  };
});

import NitroCookies from 'react-native-nitro-cookies';

const { __mockHybrid: mockHybrid } = require('react-native-nitro-modules');

test('reads cookies from the default store', async () => {
  const url = 'https://example.com/account';
  mockHybrid.get.mockResolvedValue([]);
  await expect(NitroCookies.get(url)).resolves.toEqual({});
  expect(mockHybrid.get).toHaveBeenCalledWith(url, false);
});
```

Add mock methods for the calls your test makes. Use this pattern with the React Native Jest preset and Babel transformation.
It checks JavaScript behavior, not native storage.
HybridObject creation failures happen during import, outside the wrapper methods' error normalization.
An error handler around a later cookie call cannot catch an earlier import failure.

## Documentation site

Install and run the site from its own project:

```sh
cd website
yarn install --immutable
yarn dev
```

Before submitting documentation changes, run these commands from `website/`:

```sh
yarn typecheck
yarn build
yarn preview
```

The build checks internal links, matching language paths, sidebar coverage, and references for public operations.
It also checks the English and Korean AI indexes, full text, Markdown exports, and exported links.
The full-text exports include all sidebar documentation pages.
These checks do not verify every behavioral claim.
Preview the production site under `/react-native-nitro-cookies/next/`.

Edit `website/content/`, and the menu in `website/.vitepress/site.mts`, not generated files in `website/.vitepress/dist/`.
Update the matching page under `website/content/ko/` when changing a topic.
Keep identifiers and API contracts consistent between languages.
Use consistent terms such as cookie store, scope, host-only, and WebView provider.

The [Documentation workflow](./.github/workflows/documentation.yml) builds both languages for matching pull requests.
Matching pushes to `v2` run the same checks.
Its path filters cover the site, public source, root manifest, Node and Yarn configuration, and the workflow itself.
Root contributor Markdown changes alone do not trigger it, so run the checks locally.

For deployment, set **Settings → Pages → Build and deployment → Source** to **GitHub Actions**.
The workflow checks this setting; it does not enable Pages.
The site does not change on a merge. When npm accepts a version from `v2`, the publish workflow starts the Documentation workflow on `main`, which publishes the docs of that version under `/next/`.
To publish a docs fix before the next release, follow [Publishing the site](https://github.com/l2hyunwoo/react-native-nitro-cookies/blob/main/CONTRIBUTING.md#publishing-the-site) on `main`.

## Pull requests

Use a focused branch and a [Conventional Commit](https://www.conventionalcommits.org/) title, such as `docs: correct native test setup`.
Review your diff before requesting review. Include the problem, changed behavior, validation results, and any breaking changes.
Add screenshots or videos when the UI changes.

Use this checklist in the pull request description:

- [ ] The change has one clear purpose.
- [ ] Relevant checks pass, or the description identifies what could not run and why.
- [ ] Public contracts, JSDoc, and both documentation languages agree where affected.
- [ ] Generated files were regenerated rather than edited by hand.
- [ ] Native or device changes include the tested versions, platform, and device.
- [ ] Related issues and breaking changes are identified where applicable.

## Releases

The `v2` branch releases 2.x prereleases under the `next` npm dist-tag. The 1.x line releases from `main`.

Add a changeset with `yarn changeset` for changes that need a release.
Choose `@nitro-cookies/react-native`, select patch, minor, or major, and describe the user-visible change.
Commit the generated file with your pull request. Documentation and CI-only changes do not need a release.
Run `yarn changeset status --since origin/v2` to review pending changes.

Changesets is in prerelease mode (`.changeset/pre.json`, tag `next`), so every release is `2.0.0-next.N`.
Changesets versions only the Yarn workspace. `yarn version-packages` then copies the version to `packages/nitro-ui`, which is a Bun package outside the workspace, so both packages always share one version.

When changesets reach `v2`, the [Publish 2.x workflow](./.github/workflows/publish-next.yml) opens or updates the `chore(release): version 2.x packages` pull request.
That pull request consumes the changesets, updates both `package.json` files, and writes `packages/react-native/CHANGELOG.md`.
Review the version and changelog there, then merge it. The private example apps are not versioned or published.

Merging the version pull request publishes the release. That push has no pending changesets, and npm lacks the version for at least one package, so the workflow publishes both.
It builds the React Native package, runs Nitrogen for the NitroUI package, and publishes each package with `npm publish --provenance --access public --tag next` through npm trusted publishing.
The publish job runs in the `npm` GitHub environment, which only `v2` may deploy to. Each package's trusted publisher on npm names repository `l2hyunwoo/react-native-nitro-cookies`, workflow `publish-next.yml`, and environment `npm`.
It then pushes the `vX.Y.Z-next.N` tag and creates a GitHub prerelease from the changelog entry, with installation and comparison links.
Last, it moves `latest` to the new version while `latest` is an older prerelease. For this step, the trusted publisher of each package must have **Allow npm dist-tag**. If npm refuses it, the job prints a warning with the command to run by hand.
If a run publishes to npm but fails before the tag or Release, rerun it on the same commit. It checks that npm's `gitHead` matches the commit, then does only the missing steps.

Every pull request to `v2` runs the same job as a dry run. It versions pending changesets locally, builds and packs both packages with `npm pack --dry-run`, and prints the publish, tag, and Release commands without running them.
Review changeset summaries for API availability, breaking changes, and upgrade instructions before release.

`yarn version-packages` changes local files for inspection. Do not commit that preview; the version pull request does it.
Do not use `changeset publish` as a substitute for the Publish workflow.

[GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases) preserves the existing release history.
The root `CHANGELOG.md` keeps historical entries. New entries are generated in `packages/react-native/CHANGELOG.md`.

Release checklist:

- [ ] Review the diff since the previous release and run the checks for the changed code.
- [ ] Verify the documented dependency and platform matrix against manifests, fixture results, and source API behavior.
- [ ] Exercise the playground's list/dictionary comparison, scoped deletion, headers, normalized errors, and store selection on iOS and Android.
- [ ] Record the tested app, OS, device, and source revision. Distinguish mocked checks, native tests, and manual playground results.
- [ ] Confirm the packed package exposes list queries, scoped deletion, normalized errors, and the runtime `CookieErrorCode` when preparing 1.3.0.
- [ ] Inspect the dry-run job's pack output and Release notes on the version pull request.
- [ ] Review the version and changelog in the version pull request, then merge it to publish.
- [ ] Verify the npm version, tarball contents, tag, and GitHub Release.
- [ ] Only after publication is confirmed, update release guidance in the README and matching English/Korean installation and API pages.
- [ ] Rebuild and check the site so rendered pages and AI exports describe the same release state.
- [ ] Review the generated Release body and add the release-specific upgrade instructions.

Keep API availability notices aligned with published releases. List queries, scoped deletion, normalized errors, and the runtime `CookieErrorCode` export were added in 1.3.0.

## Issues and questions

Use [Issues](https://github.com/l2hyunwoo/react-native-nitro-cookies/issues) for bugs, feature requests, and questions.
Use the bug form for reproducible failures. For other topics, open a blank issue with a clear title.
Include library, React Native, and Nitro versions, the OS, and the relevant store or WebView provider when reporting native behavior.

By contributing, you agree to license your contributions under the MIT License.
