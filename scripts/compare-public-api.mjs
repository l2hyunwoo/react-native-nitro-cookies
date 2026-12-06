#!/usr/bin/env node
// Usage: node scripts/compare-public-api.mjs [--base <git-ref>]
// When packages/nitro-ui exists, its API must also equal the RN package's API (checked in both modes).
// Prints the public API of the RN package (packages/react-native on v2, package on 1.x) as JSON, read from its emitted
// declarations. With --base, also extracts it at <git-ref> and exits 1 on any difference.
import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, rmSync, symlinkSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const ts = createRequire(join(root, "package.json"))("typescript");
const flags = ts.TypeFormatFlags.NoTruncation;

// v2 keeps the RN package in packages/react-native; 1.x (the usual --base) in package/.
const rnPackage = (repoRoot) =>
  [join(repoRoot, "packages/react-native"), join(repoRoot, "package")].find(existsSync);

// configPkg supplies tsconfig.build.json; the NitroUI package has none and uses the RN one.
function extractApi(pkg, configPkg = pkg) {
  const entry = ["src/index.ts", "src/index.tsx"].map((f) => join(pkg, f)).find(existsSync);
  const parsed = ts.getParsedCommandLineOfConfigFile(
    join(configPkg, "tsconfig.build.json"),
    {},
    { ...ts.sys, onUnRecoverableConfigFileDiagnostic: () => {} },
  );
  const options = {
    ...parsed.options,
    rootDir: pkg,
    noEmit: false,
    declaration: true,
    emitDeclarationOnly: true,
    outDir: join(pkg, ".public-api"),
  };
  // Emit declarations in memory under package/, so imports still resolve through its node_modules.
  const files = new Map();
  ts.createProgram([entry], options).emit(
    undefined,
    (name, text) => files.set(resolve(name), text),
  );
  const declarations = join(pkg, ".public-api/src/index.d.ts");
  if (!files.has(declarations)) throw new Error(`no declarations emitted in ${pkg}`);

  const host = ts.createCompilerHost(options);
  const { fileExists, readFile, directoryExists } = host;
  const virtualDir = join(pkg, ".public-api");
  host.directoryExists = (d) =>
    resolve(d).startsWith(virtualDir) || directoryExists(d);
  host.fileExists = (f) => files.has(resolve(f)) || fileExists(f);
  host.readFile = (f) => files.get(resolve(f)) ?? readFile(f);
  host.getSourceFile = (f, lang) => {
    const text = host.readFile(f);
    return text === undefined ? undefined : ts.createSourceFile(f, text, lang);
  };
  const program = ts.createProgram([declarations], options, host);
  const checker = program.getTypeChecker();
  const mod = checker.getSymbolAtLocation(program.getSourceFile(declarations));

  const members = (type) =>
    checker
      .getPropertiesOfType(type)
      .map((p) => {
        const optional = p.flags & ts.SymbolFlags.Optional ? "?" : "";
        const value = p.valueDeclaration ?? p.declarations?.[0];
        if (p.flags & ts.SymbolFlags.EnumMember) {
          return `${p.name} = ${JSON.stringify(checker.getConstantValue(value))}`;
        }
        const t = checker.getTypeOfSymbolAtLocation(p, value);
        return `${p.name}${optional}: ${checker.typeToString(t, undefined, flags)}`;
      })
      .sort();

  const describe = (type) =>
    type.flags & ts.TypeFlags.Object &&
    checker.getPropertiesOfType(type).length > 0 &&
    type.getCallSignatures().length === 0
      ? `{ ${members(type).join("; ")} }`
      : checker.typeToString(
          type,
          undefined,
          flags | ts.TypeFormatFlags.InTypeAlias,
        );

  const exports = checker
    .getExportsOfModule(mod)
    .map((exp) => {
      const symbol =
        exp.flags & ts.SymbolFlags.Alias ? checker.getAliasedSymbol(exp) : exp;
      const decl = symbol.valueDeclaration ?? symbol.declarations[0];
      // `export type { x }` removes the value for callers although the alias resolves to the same symbol.
      const typeOnly = exp.declarations?.some(
        (d) =>
          ts.isExportSpecifier(d) &&
          (d.isTypeOnly || d.parent.parent.isTypeOnly),
      );
      const typeParameters = symbol.declarations
        .find(
          (d) => ts.isInterfaceDeclaration(d) || ts.isTypeAliasDeclaration(d),
        )
        ?.typeParameters?.map((p) => p.getText().replace(/\s+/g, " "));
      const name = typeParameters
        ? `${exp.name}<${typeParameters.join(", ")}>`
        : exp.name;
      const entry = describeExport(symbol, decl);
      return {
        name,
        kind: typeOnly ? `type-only ${entry.kind}` : entry.kind,
        type: entry.type,
      };
    })
    .sort((a, b) => a.name.localeCompare(b.name));

  function describeExport(symbol, decl) {
    if (symbol.flags & ts.SymbolFlags.Enum) {
      const type = checker.getTypeOfSymbolAtLocation(symbol, decl);
      return {
        kind: "enum",
        type: `{ ${members(type).join("; ")} }`,
      };
    }
    if (symbol.flags & ts.SymbolFlags.Value) {
      const type = checker.getTypeOfSymbolAtLocation(symbol, decl);
      return { kind: "value", type: describe(type) };
    }
    return {
      kind: "type",
      type: describe(checker.getDeclaredTypeOfSymbol(symbol)),
    };
  }

  const nitro = checker
    .getExportsOfModule(mod)
    .find((e) => e.name === "NitroCookies");
  if (!nitro) throw new Error("NitroCookies export not found");
  const nitroType = checker.getTypeOfSymbolAtLocation(
    nitro,
    nitro.valueDeclaration,
  );
  const nitroMembers = checker
    .getPropertiesOfType(nitroType)
    .map((p) => ({
      name: p.name,
      signature: checker.typeToString(
        checker.getTypeOfSymbolAtLocation(p, p.valueDeclaration),
        undefined,
        flags,
      ),
    }))
    .sort((a, b) => a.name.localeCompare(b.name));

  return { exports, NitroCookies: { members: nitroMembers } };
}

function lines(api) {
  return [
    ...api.exports.map((e) => `export ${e.kind} ${e.name}: ${e.type}`),
    ...api.NitroCookies.members.map(
      (m) => `NitroCookies.${m.name}: ${m.signature}`,
    ),
  ];
}

// Prints the differences and returns whether the two APIs are equal.
function same(expected, actual, label) {
  const before = new Set(lines(expected));
  const after = new Set(lines(actual));
  const removed = [...before].filter((l) => !after.has(l));
  const added = [...after].filter((l) => !before.has(l));
  if (removed.length === 0 && added.length === 0) {
    console.error(`Public API matches ${label}.`);
    return true;
  }
  console.error(`Public API differs from ${label}:`);
  for (const l of removed) console.error(`- ${l}`);
  for (const l of added) console.error(`+ ${l}`);
  return false;
}

const baseIndex = process.argv.indexOf("--base");
const current = extractApi(rnPackage(root));
const nitroUi = join(root, "packages/nitro-ui");
const hostsMatch =
  !existsSync(nitroUi) ||
  same(current, extractApi(nitroUi, rnPackage(root)), "the RN package (NitroUI package)");
if (baseIndex === -1) {
  console.log(JSON.stringify(current, null, 2));
  process.exit(hostsMatch ? 0 : 1);
}

const ref = process.argv[baseIndex + 1];
if (!ref) throw new Error("--base needs a git ref");
const dir = mkdtempSync(join(tmpdir(), "public-api-base-"));
const git = (...args) =>
  execFileSync("git", ["-C", root, ...args], { stdio: "pipe" });
let base;
try {
  git("worktree", "add", "--detach", dir, ref);
  // shortcut: the base ref is typechecked against this checkout's node_modules; a base with different deps may resolve differently.
  for (const sub of ["node_modules", "package/node_modules"]) {
    if (existsSync(join(root, sub)))
      symlinkSync(join(root, sub), join(dir, sub));
  }
  base = extractApi(rnPackage(dir));
} finally {
  git("worktree", "remove", "--force", dir);
  rmSync(dir, { recursive: true, force: true });
}

process.exit(same(base, current, ref) && hostsMatch ? 0 : 1);
