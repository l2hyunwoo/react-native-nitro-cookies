#!/usr/bin/env node
// Copies the shared sources in packages/core into each host package.
// Usage: node scripts/materialize.mjs [--check]
// --check exits 1 when a copy is missing or differs from its source, without writing.
import { cpSync, existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const core = join(root, 'packages/core');
const hosts = ['react-native', 'nitro-ui'].map((h) => join(root, 'packages', h));
// Shared directories. Host-owned files (src/host.ts, RN package classes) live next to the copies.
// shortcut: files deleted from core are not deleted from hosts; remove them by hand.
const shared = ['src', 'ios', 'android/src/main/java'];

function files(dir) {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? files(path) : [path];
  });
}

const check = process.argv.includes('--check');
const stale = [];
for (const source of shared.flatMap((d) => files(join(core, d)))) {
  const rel = relative(core, source);
  for (const host of hosts) {
    const target = join(host, rel);
    const same =
      existsSync(target) && readFileSync(target).equals(readFileSync(source));
    if (same) continue;
    if (check) stale.push(relative(root, target));
    else cpSync(source, target);
  }
}
if (stale.length) {
  console.error(
    `Out of sync with packages/core (run node scripts/materialize.mjs):\n${stale.join('\n')}`
  );
  process.exit(1);
}
