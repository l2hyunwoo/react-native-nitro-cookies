# Changesets

Run `yarn changeset` from the repository root for changes that need a package release.
Select `@nitro-cookies/react-native`, choose patch, minor, or major, and describe the change.
Commit the generated file with your change. Documentation and CI-only changes do not need a release.

This branch is in prerelease mode with the `next` tag, so versions are `2.0.0-next.N`.
`yarn version-packages` also gives `packages/nitro-ui` the same version; Changesets does not see that Bun package.
Run `yarn changeset status --since origin/v2` to review pending releases.
The private example apps are not versioned or published.

Pushes to `v2` open or update the version pull request, which consumes changesets and generates `packages/react-native/CHANGELOG.md`.
Merging it publishes both packages to npm under `next` and creates the tag and GitHub prerelease.
`yarn version-packages` changes local files for inspection. Do not commit that preview.
Do not run `changeset publish`; the Publish 2.x workflow builds and verifies both packages before publication.

See [Releases](../CONTRIBUTING.md#releases) for the complete process.
