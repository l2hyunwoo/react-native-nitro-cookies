import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import {
  mkdirSync,
  mkdtempSync,
  readFileSync,
  readdirSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { afterEach, beforeEach, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const CLI = fileURLToPath(new URL('../bin/cli.js', import.meta.url));

let app;
beforeEach(() => {
  app = mkdtempSync(join(tmpdir(), 'nitro-check-'));
});
afterEach(() => rmSync(app, { recursive: true, force: true }));

function run(args, files) {
  for (const [file, content] of Object.entries(files)) {
    mkdirSync(dirname(join(app, file)), { recursive: true });
    writeFileSync(join(app, file), content);
  }
  return spawnSync(process.execPath, [CLI, ...args], {
    cwd: app,
    encoding: 'utf8',
  });
}

/** Finding locations as `file:line rule`, plus the exit code. */
function check(files) {
  const { status, stdout } = run(['check', '--json'], files);
  const { findings, errors } = JSON.parse(stdout);
  return {
    status,
    errors,
    found: findings.map(({ file, line, rule }) => `${file}:${line} ${rule}`),
  };
}

const SAMPLE = "import CookieManager from '@react-native-cookies/cookies';\n";

test('finds every way to load the old package', () => {
  const { status, found } = check({
    'a.ts': SAMPLE,
    'b.js': "const C = require('@react-native-community/cookies');",
    'b.ts': "import C = require('@react-native-cookies/cookies');",
    'c.test.js': "jest.mock('@react-native-cookies/cookies');",
    'd.ts': "import C from 'react-native-nitro-cookies';",
    'other.js': "import x from '@react-native-cookies/cookies-extra';",
    'node_modules/lib/index.js': SAMPLE,
  });
  assert.equal(status, 1);
  assert.deepEqual(found, [
    'a.ts:1 old-import',
    'b.js:1 old-import',
    'b.ts:1 old-import',
    'c.test.js:1 old-import',
    'd.ts:1 old-import',
  ]);
});

test('reports a used write result and a missing flush', () => {
  const { status, found } = check({
    'login.tsx': [
      "import Cookies, { NitroCookies } from '@nitro-cookies/react-native';",
      'export const a = async (url: string) => {',
      "  Cookies.setSync(url, { name: 'a', value: 'b' });",
      "  if (NitroCookies.setFromResponseSync(url, 'a=b')) return;",
      '};',
    ].join('\n'),
  });
  assert.equal(status, 0);
  assert.deepEqual(found, ['login.tsx:3 no-flush', 'login.tsx:4 write-result']);
});

test('accepts a flush in another file and ignores other objects', () => {
  const { found } = check({
    'login.js':
      "import C from '@nitro-cookies/react-native';\nC.setSync(url, cookie);\nconst ok = storage.setSync(1);",
    'logout.js': "import C from '@nitro-cookies/react-native';\nC.flush();",
  });
  assert.deepEqual(found, []);
});

test('accepts async writes, which wait for the system and the disk', () => {
  const { found } = check({
    'a.js':
      "import C from '@nitro-cookies/react-native';\nconst ok = await C.set(u, c);\nconst all = await C.setMany(u, cs);\nconst saved = await C.setFromResponse(u, header);\nawait C.clearAll();",
  });
  assert.deepEqual(found, []);
});

test('distinguishes input checks from Android acceptance', () => {
  const { stdout } = run(['check', '--json'], {
    'a.js':
      "import C from '@nitro-cookies/react-native';\nif (C.setFromResponseSync(u, header)) go();\nC.flush();",
  });
  const { findings } = JSON.parse(stdout);
  assert.equal(findings.length, 1);
  assert.equal(findings[0].rule, 'write-result');
  assert.match(findings[0].message, /can return true/);
  assert.match(findings[0].fix, /await setFromResponse\(\)/);
});

test('reports a sync deletion without a flush', () => {
  const { found } = check({
    'a.js':
      "import C from '@nitro-cookies/react-native';\nconst removed = C.clearByNameSync(u, n);",
  });
  assert.deepEqual(found, ['a.js:2 no-flush']);
});

test('tells a read result from an ignored one', () => {
  const { stdout } = run(['check', '--json'], {
    'a.tsx': [
      "import C from '@nitro-cookies/react-native';",
      'C.flush();',
      'if (C.setSync(u, c)) go();',
      'const save = () => C.setSync(u, c);',
      'const a = () => { const ok = (C as any).setSync(u, c); };',
      'const b = () => { C.setSync(u, c); void C.setSync(u, c); ready && C.setSync(u, c); C.setSync(u, c), close(); };',
      'const d = <Button onPress={() => C.setSync(u, c)} />;',
      'const f = <Auth save={() => C.setSync(u, c)} />;',
      'function e(C: Map<string, string>) { return C.setSync(u, c); }',
    ].join('\n'),
  });
  assert.deepEqual(
    JSON.parse(stdout).findings.map(({ line, severity }) => [line, severity]),
    [
      [3, 'warning'],
      [5, 'warning'],
      [4, 'info'],
      [8, 'info'],
    ]
  );
});

test('keeps the value of a name until it is assigned again', () => {
  const load = "import C from '@nitro-cookies/react-native';";
  const { status, found } = check({
    'alias.js': `${load}\nlet m = C;\nfunction reset() { m = {}; }\nm.clearByNameSync(u, n);`,
    'first.js': `${load}\nlet m;\nm = C;\nconst ok = m.setSync(u, c);`,
    'other.js': `${load}\nlet m = {};\nm = [];`,
    'taken.js': `${load}\nvar x = C;\nconst saved = x;\nvar { a: x } = { a: 1 };\nsaved.clearByNameSync(u, n);\nx.setSync(u, c);`,
    'unset.js': `${load}\nvar setSync;\nvar { setSync } = C;\nconst ok = setSync(u, c);`,
  });
  assert.equal(status, 0);
  assert.deepEqual(found, [
    'first.js:4 write-result',
    'first.js:4 no-flush',
    'unset.js:4 write-result',
    'alias.js:3 calls-not-visible',
    'taken.js:4 calls-not-visible',
  ]);
});

test('changes no file and prints a place and a fix', () => {
  const { stdout } = run(['check'], { 'a.js': SAMPLE });
  assert.match(stdout, /^a\.js:\d+:\d+ {2}\w+ {2}[\w-]+\n {2}.+\n {2}Fix: .+/);
  assert.deepEqual(readdirSync(app), ['a.js']);
  assert.equal(readFileSync(join(app, 'a.js'), 'utf8'), SAMPLE);
});

test('exits with 2 when it cannot finish', () => {
  assert.equal(run(['check', 'missing'], {}).status, 2);
  assert.equal(run(['check', '--fix'], {}).status, 2);
  assert.equal(run([], {}).status, 2);
  const { status, errors } = check({ 'broken.js': `${SAMPLE}\nconst = ;` });
  assert.equal(status, 2);
  assert.equal(errors[0].file, 'broken.js');
});
