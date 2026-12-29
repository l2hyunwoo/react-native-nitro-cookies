'use strict';

const source = require('./source');
const { name } = require('../package.json');

const DOCS =
  'https://l2hyunwoo.github.io/react-native-nitro-cookies/next/guides/migration';
const OLD_MODULES = new Set([
  '@react-native-cookies/cookies',
  '@react-native-community/cookies',
  // 1.x
  'react-native-nitro-cookies',
]);
const MODULES = new Set([...OLD_MODULES, name]);
// Async methods wait for Android to accept and save the change. These do not.
const WRITES = new Set(['setSync', 'setManySync', 'setFromResponseSync']);
const UNSAVED = new Set([...WRITES, 'clearCookieSync', 'clearByNameSync']);

/**
 * 'used' when this code reads the result of a write, 'unknown' when it hands the
 * result to other code, otherwise 'unused'.
 */
function resultUse(call, ancestors) {
  let child = call;
  for (let index = ancestors.length - 1; index >= 0; index -= 1) {
    const parent = ancestors[index];
    const next = ancestors[index - 1];
    if (parent.type === 'ExpressionStatement' || parent.operator === 'void') {
      return 'unused';
    }
    if (
      parent.type === 'SequenceExpression' &&
      parent.expressions.at(-1) !== child
    ) {
      return 'unused';
    }
    if (parent.type === 'ArrowFunctionExpression') {
      // React ignores what event props return. Other props can read it.
      const isEvent =
        next?.type === 'JSXExpressionContainer' &&
        /^on[A-Z]/.test(ancestors[index - 2]?.name?.name);
      return isEvent ? 'unused' : 'unknown';
    }
    if (
      /^(ReturnStatement|ArrayExpression|ObjectProperty|(Optional)?CallExpression)$/.test(
        parent.type
      ) &&
      !(source.isMember(child) && parent.callee === child)
    ) {
      return 'unknown';
    }
    // `ready && set()`, `a ? set() : b`, and `a, set()` have the value of the call.
    const isLastValue =
      parent.right === child ||
      parent.consequent === child ||
      parent.alternate === child ||
      parent.expressions?.at(-1) === child;
    const isValue =
      isLastValue &&
      /^(Logical|Conditional|Sequence)Expression$/.test(parent.type);
    if (!source.isCast(parent) && !isValue && parent.callee !== child) {
      return 'used';
    }
    child = parent;
  }
  return 'unused';
}

function findProblems(root) {
  const findings = [];
  const unflushed = [];
  let flushes = false;
  let possibleFlush = false;
  const add = (file, node, severity, rule, message, fix) =>
    findings.push({
      rule,
      severity,
      file,
      line: node.loc.start.line,
      column: node.loc.start.column + 1,
      message,
      fix,
      docs: DOCS,
    });

  const usesPackage = (code) =>
    (code.includes('\\') && /\b(import|export|require|jest)\b/.test(code)) ||
    [...MODULES].some((module) => code.includes(module));
  const { filesScanned, errors } = source.readSources(
    root,
    usesPackage,
    (file, ast) => {
      const { valueOf, reassigned } = source.createResolver(ast, MODULES, [
        'default',
        'NitroCookies',
      ]);
      for (const { node, ancestors, right } of reassigned) {
        if (!valueOf(node, ancestors) && !valueOf(right, ancestors)) continue;
        add(
          file,
          node,
          'info',
          'calls-not-visible',
          `\`${node.name}\` gets another value here, so the check cannot tell which calls through it use this package.`,
          `Read the calls that use \`${node.name}\` yourself.`
        );
      }
      source.walk(ast.program, (node, ancestors) => {
        const specifier = source.moduleSpecifier(node);
        if (OLD_MODULES.has(specifier?.value)) {
          add(
            file,
            specifier,
            'error',
            'old-import',
            `This still loads ${specifier.value}.`,
            `Use '${name}'. The default export has the same method names.`
          );
        }
        if (!/^(Optional)?CallExpression$/.test(node.type)) return;
        const method = valueOf(node.callee, ancestors);
        if (method?.uncertain) {
          const maybeFlush = method.uncertain === 'flush';
          if (maybeFlush) possibleFlush = true;
          add(
            file,
            node,
            'info',
            'calls-not-visible',
            'Another function assigns this alias. The check cannot tell whether the assignment ran before this call.',
            maybeFlush
              ? 'Verify that this call flushes the sync changes on Android.'
              : 'Check the assignment and the call order.'
          );
          return;
        }
        if (method === 'flush') flushes = true;
        if (UNSAVED.has(method)) unflushed.push({ file, node, method });
        if (!WRITES.has(method)) return;
        const use = resultUse(node, ancestors);
        if (use === 'unused') return;
        add(
          file,
          node,
          use === 'used' ? 'warning' : 'info',
          'write-result',
          `On Android, ${method}() can return true even if CookieManager rejects a cookie.${use === 'used' ? '' : ' The check cannot see whether the caller reads this result.'}`,
          `Use \`await ${method.replace('Sync', '')}()\` to check whether Android accepted the cookies.`
        );
      });
    }
  );

  if (unflushed.length > 0 && !flushes && !possibleFlush) {
    const [{ file, node, method }] = unflushed;
    add(
      file,
      node,
      'warning',
      'no-flush',
      `The app never calls flush(). On Android, ${method}() returns before the change is on disk, so the change can be lost if the app stops soon after. Calls like this one: ${unflushed.length}.`,
      `Use \`await ${method.replace('Sync', '')}()\`, which saves the change, or call \`await NitroCookies.flush()\` after it.`
    );
  }
  return { filesScanned, findings, errors };
}

module.exports = { findProblems };
