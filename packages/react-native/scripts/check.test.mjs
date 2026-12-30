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
import process from 'node:process';
import { afterEach, beforeEach, test } from 'node:test';
import { fileURLToPath, URL } from 'node:url';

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

test('checks escaped package names', () => {
  const { status, found } = check({
    'a.js': String.raw`import C from '@react-native-cookies/cook\u0069es';`,
  });
  assert.equal(status, 1);
  assert.deepEqual(found, ['a.js:1 old-import']);
});

test('reports a reassignment that introduces a cookie alias', () => {
  const { found } = check({
    'a.js':
      "import C from '@nitro-cookies/react-native';\nlet m = {}; m = C; m.clearAll();",
  });
  assert.deepEqual(found, ['a.js:2 calls-not-visible']);
});

test('does not assume that a different function initialized flush', () => {
  for (const init of ['', 'init();']) {
    const { found } = check({
      'a.js': `import C from '@nitro-cookies/react-native';
let flush;
function init() { flush = C.flush; }
${init}
flush?.();
C.setSync(u, c);`,
    });
    assert.deepEqual(found, ['a.js:5 calls-not-visible']);
  }
});

test('uses a missing property default but respects supplied values', () => {
  const { found } = check({
    'a.js': `import C from '@nitro-cookies/react-native';
const { manager = C } = {};
const { other = C } = { other: storage };
const { unknown = C } = options;
if (manager.setSync(u, c)) go();
if (other.setSync(u, c)) go();
if (unknown.setSync(u, c)) go();
const { a = C, b = C, d = C } = {a: undefined, b: null, d: void 0};
if (a.setSync(u,c)) go();
if (b?.setSync(u,c)) go();
if (d.setSync(u,c)) go();`,
  });
  assert.deepEqual(found, [
    'a.js:5 write-result',
    'a.js:5 no-flush',
    'a.js:9 write-result',
    'a.js:11 write-result',
  ]);
});

test('keeps only methods included in a rest object', () => {
  const { found } = check({
    'a.js': `import C from '@nitro-cookies/react-native';
const { flush, setSync, ...writes } = C;
const alias = writes;
alias.flush?.();
if (alias.setSync?.(u, c)) go();
alias.setManySync(u, cs);`,
  });
  assert.deepEqual(found, ['a.js:6 no-flush']);
});

test('preserves rest exclusions and uncertainty across functions', () => {
  const load = "import C from '@nitro-cookies/react-native';";
  const initialize = 'let m; function init() { m = C; } init();';
  const { found } = check({
    'a.js': `${load}
${initialize}
const { flush, ...rest } = m;
rest.flush?.();
C.setSync(u, c);`,
  });
  assert.deepEqual(found, ['a.js:5 no-flush']);
  const nested = check({
    'b.js': `${load}
${initialize}
let flush; function setup() { flush = m.flush; } setup();
C.setSync(u, c);
flush?.();`,
  });
  assert.deepEqual(nested.found, ['b.js:5 calls-not-visible']);
});

test('uses the CLI parser even when the scanned app has a parser', () => {
  const { status, found } = check({
    'node_modules/@babel/parser/index.js': 'module.exports = {};',
    'login.js': SAMPLE,
  });
  assert.equal(status, 1);
  assert.deepEqual(found, ['login.js:1 old-import']);
});

test(
  'escapes control characters in text and preserves JSON paths',
  {
    skip: process.platform === 'win32',
  },
  () => {
    const file = 'a\n\r\t\x1b\u0085\u202e\u2028.js';
    const files = { [file]: SAMPLE };
    const { stdout, status } = run(['check'], files);
    assert.equal(status, 1);
    assert.ok(
      stdout.startsWith(
        String.raw`a\u000a\u000d\u0009\u001b\u0085\u202e\u2028.js:1:`
      )
    );
    const json = run(['check', '--json'], files);
    assert.equal(JSON.parse(json.stdout).findings[0].file, file);
  }
);

test('keeps diagnostic messages on one line', () => {
  const { stderr, status } = run(['check', 'missing\npath'], {});
  assert.equal(status, 2);
  assert.ok(stderr.includes(String.raw`missing\u000apath`));
  assert.equal(stderr.trimEnd().split('\n').length, 1);
});
