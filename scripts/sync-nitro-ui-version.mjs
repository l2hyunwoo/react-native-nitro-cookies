#!/usr/bin/env node
// Changesets versions only the yarn workspace; the NitroUI package (a Bun package outside it)
// is released with the same version as the React Native package.
import { readFileSync, writeFileSync } from "node:fs";

const { version } = JSON.parse(
  readFileSync("packages/react-native/package.json", "utf8"),
);
const path = "packages/nitro-ui/package.json";
const pkg = JSON.parse(readFileSync(path, "utf8"));
pkg.version = version;
writeFileSync(path, JSON.stringify(pkg, null, 2) + "\n");
