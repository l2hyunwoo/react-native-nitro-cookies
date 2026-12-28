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
// @react-native-cookies/cookies called flush() on Android after each of these.
const FLUSHED_BEFORE = new Set(['set', 'setFromResponse', 'clearAll']);
const RESULT_CHANGED = new Set(['set', 'setFromResponse']);

/**
 * 'used' when this code reads the result of a write, 'unknown' when it hands the
 * promise to other code, otherwise 'unused'.
 */
function resultUse(call, ancestors) {
  let child = call;
  for (let index = ancestors.length - 1; index >= 0; index -= 1) {
    const parent = ancestors[index];
    const next = ancestors[index - 1];
    const isWrapper =
      source.isCast(parent) || parent.type === 'AwaitExpression';
    const isChained =
      source.isMember(parent) &&
      parent.object === child &&
      /^(then|catch|finally)$/.test(parent.property.name) &&
      next.callee === parent;
    if (isChained && parent.property.name === 'then') {
      const [callback] = next.arguments;
      if (!callback || !source.isFunction(callback)) return 'unknown';
      if (callback.params.length > 0) return 'used';
      return 'unused';
    }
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
    if (!isWrapper && !isChained && !isValue && parent.callee !== child) {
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
    [...MODULES].some((module) => code.includes(module));
  const { filesScanned, errors } = source.readSources(
    root,
    usesPackage,
    (file, ast) => {
      const { valueOf, reassigned } = source.createResolver(ast, MODULES, [
        'default',
        'NitroCookies',
      ]);
      for (const { node, ancestors } of reassigned) {
        if (!valueOf(node, ancestors)) continue;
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
        if (method === 'flush') flushes = true;
        if (FLUSHED_BEFORE.has(method)) unflushed.push({ file, node, method });
        if (!RESULT_CHANGED.has(method)) return;
        const use = resultUse(node, ancestors);
        if (use === 'unused') return;
        add(
          file,
          node,
          use === 'used' ? 'warning' : 'info',
          'write-result',
          `On Android, ${method}() resolves to true without waiting for the system to accept the cookie. @react-native-cookies/cookies returned the system's answer.${use === 'used' ? '' : ' The check cannot see whether the caller reads this result.'}`,
          'Do not use the result as proof of a write on Android. Read the cookie back if the app depends on it.'
        );
      });
    }
  );

  if (unflushed.length > 0 && !flushes) {
    const [{ file, node, method }] = unflushed;
    add(
      file,
      node,
      'warning',
      'no-flush',
      `The app never calls flush(). @react-native-cookies/cookies flushed cookies to disk on Android after ${method}(); this package does not. Calls like this one: ${unflushed.length}.`,
      'Call `await NitroCookies.flush()` after the writes that must survive if Android stops the app, such as login and logout.'
    );
  }
  return { filesScanned, findings, errors };
}

module.exports = { findProblems };
