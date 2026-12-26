# Contributing to Nitro Cookies

Keep contributions focused on one change. Follow the [Code of Conduct](./CODE_OF_CONDUCT.md) in project discussions.

## Setup

Use the Node.js version in [`.nvmrc`](./.nvmrc) and the repository's Yarn 4.18.1 release.
Root Yarn workspaces contain `package/` and `example/`. The documentation site in `website/` is a separate Yarn project.
Use Yarn for repository dependencies. The Publish workflow uses Changesets for versions and npm for registry publication.

For native work, install the [React Native development tools](https://reactnative.dev/docs/set-up-your-environment).
Android requires the Android SDK and JDK 17. Apple development requires macOS, Xcode, and Ruby with Bundler.
Install the simulator runtimes needed for iOS or tvOS tests.

Clone your fork, then run these commands from the repository root:

```sh
yarn install --immutable
yarn nitrogen
```

For the iOS example, install the gems and Pods from `example/`:

```sh
cd example
bundle install
bundle exec pod install --project-directory=ios
```

The Gemfile is `example/Gemfile`. The example Podfile is `example/ios/Podfile`.
Run Nitrogen after changing a `*.nitro.ts` specification. Run Pod installation again after changing native dependencies or generated bridge files.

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
| `.github/fixtures/` | Isolated Apple native test hosts |
| `.github/scripts/` | Apple fixture test scripts |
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
See the [example guide](./example/README.md) for native builds, device selection, instrumentation, Apple fixtures, and harness commands.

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
Preview the production site under `/react-native-nitro-cookies/`.

Edit `website/content/`, and the menu in `website/.vitepress/site.mts`, not generated files in `website/.vitepress/dist/`.
Update the matching page under `website/content/ko/` when changing a topic.
Keep identifiers and API contracts consistent between languages.
Use consistent terms such as cookie store, scope, host-only, and WebView provider.

The [Documentation workflow](./.github/workflows/documentation.yml) builds both languages for matching pull requests.
Matching pushes to `main` run the same checks.
Its path filters cover the site, public source, root manifest, Node and Yarn configuration, and the workflow itself.
Root contributor Markdown changes alone do not trigger it, so run the checks locally.

For deployment, set **Settings → Pages → Build and deployment → Source** to **GitHub Actions**.
The workflow checks this setting; it does not enable Pages.
### Publishing the site

Pull requests and merges only build and check the site. The public site changes when a version is published to npm:

- `/react-native-nitro-cookies/` shows the docs of the `latest` version of `react-native-nitro-cookies`.
- `/react-native-nitro-cookies/next/` shows the docs of the `next` version of `@nitro-cookies/react-native`.

After npm accepts a version, the release workflow starts `documentation.yml` on `main`. It builds both parts from their release tags, so docs merged after a release wait for the next one. If the publish fails, the site does not change.

To publish a docs fix before the next release:

1. Merge the fix into `main`, or into `v2` for the prerelease docs. This keeps it in later versions.
2. Copy only that commit to the branch `docs/v<version>` of the published version. If the branch exists on GitHub, use `git switch "docs/v$version"` instead of creating it.

   ```sh
   git fetch origin --tags
   version=$(npm view react-native-nitro-cookies dist-tags.latest)
   git switch --no-track -c "docs/v$version" "v$version"
   git cherry-pick -x <commit>
   git push origin "docs/v$version"
   ```

   For the prerelease docs, use the prerelease version and its tag:

   ```sh
   version=$(npm view @nitro-cookies/react-native dist-tags.next)
   git switch --no-track -c "docs/v$version" "v$version"
   ```

3. Start the workflow from the repository root. This needs an authenticated GitHub CLI with workflow permission. The workflow uses the `docs/v<version>` branch instead of the tag.

   ```sh
   yarn docs:deploy
   ```

The branch may change only `website/`; the workflow stops otherwise. The next release has its own tag, so the branch is no longer used after it.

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

Add a changeset with `yarn changeset` for changes that need a release.
Choose `react-native-nitro-cookies`, select patch, minor, or major, and describe the user-visible change.
Commit the generated file with your pull request. Documentation and CI-only changes do not need a release.
Run `yarn changeset status` to review pending changes.

When changesets reach `main`, the [Publish workflow](./.github/workflows/publish.yml) opens or updates the `chore(release): version packages` pull request.
That pull request consumes the changesets, updates `package/package.json`, and writes `package/CHANGELOG.md`.
Review the version and changelog there, then merge it. The private example app is not versioned or published.

Merging the version pull request publishes the release. That push has no pending changesets, and npm does not have the version in `package/package.json`, so the Publish workflow publishes it.
To rehearse before merging, check out the version pull request branch and run `yarn prepare && npm publish --dry-run` in `package/`.
A manual Publish run on `main` (with optional `dry_run`) publishes or resumes the version committed on `main`.
A manual run rejects a version that npm or a tag already has from another commit.
If a run publishes to npm but fails before the tag or Release, rerun it on the same commit. It checks that npm's `gitHead` matches the commit, then creates only the missing tag and Release.

A normal run builds the library, verifies its outputs, and publishes to npm with provenance.
It then pushes the `vX.Y.Z` tag and creates a GitHub Release from the changelog entry, with installation and comparison links.
A dry run builds the package and runs `npm publish --dry-run` without tagging or creating a Release.
Review changeset summaries for API availability, breaking changes, and upgrade instructions before release.

`yarn version-packages` changes local files for inspection. Do not commit that preview; the version pull request does it.
Do not use `changeset publish` as a substitute for the Publish workflow.
The old `release-it` entry point has been removed.

[GitHub Releases](https://github.com/l2hyunwoo/react-native-nitro-cookies/releases) preserves the existing release history.
The root `CHANGELOG.md` keeps historical entries. New entries are generated in `package/CHANGELOG.md`.

Release checklist:

- [ ] Review the diff since the previous release and run the checks for the changed code.
- [ ] Verify the documented dependency and platform matrix against manifests, fixture results, and source API behavior.
- [ ] Exercise the playground's list/dictionary comparison, scoped deletion, headers, normalized errors, and store selection on iOS and Android.
- [ ] Record the tested app, OS, device, and source revision. Distinguish mocked checks, native fixtures, and manual playground results.
- [ ] Confirm the packed package exposes list queries, scoped deletion, normalized errors, and the runtime `CookieErrorCode` when preparing 1.3.0.
- [ ] Rehearse the intended version on the version pull request branch with `npm publish --dry-run` and inspect build and package output.
- [ ] Review the version and changelog in the version pull request, then merge it to publish.
- [ ] Verify the npm version, tarball contents, tag, and GitHub Release.
- [ ] Check the documented versions in the version pull request. `yarn version-packages` updates them with `scripts/docs-versions.mjs`, and `website/scripts/llms.mjs` reads the version from `package/package.json`.
- [ ] When a release adds APIs, update their availability notices in the matching English/Korean pages, `website/scripts/llms.mjs`, and `website/scripts/check.mjs`.
- [ ] Review the generated Release body and add the release-specific upgrade instructions.

Keep API availability notices aligned with published releases. List queries, scoped deletion, normalized errors, and the runtime `CookieErrorCode` export were added in 1.3.0.

## Issues and questions

Use [Issues](https://github.com/l2hyunwoo/react-native-nitro-cookies/issues) for bugs, feature requests, and questions.
Use the bug form for reproducible failures. For other topics, open a blank issue with a clear title.
Include library, React Native, and Nitro versions, the OS, and the relevant store or WebView provider when reporting native behavior.

By contributing, you agree to license your contributions under the MIT License.
