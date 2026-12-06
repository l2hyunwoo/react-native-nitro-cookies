import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import {
  chmodSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
  mkdirSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";
import { parse } from "yaml";

const RN = "@nitro-cookies/react-native";
const UI = "@nitro-cookies/nitro-ui";
const root = fileURLToPath(new URL("../../", import.meta.url));
const release = parse(
  readFileSync(join(root, ".github/workflows/publish-next.yml"), "utf8"),
);
const publishSteps = release.jobs.publish.steps;
const check = publishSteps.find((step) => step.id === "version");
const notes = publishSteps.find((step) => step.id === "release_notes");

function writeJson(path, value) {
  writeFileSync(path, JSON.stringify(value, null, 2) + "\n");
}

function fixture(t, version = "2.0.0-next.0") {
  const cwd = mkdtempSync(join(tmpdir(), "nitro-changesets-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  // Fake `npm view <pkg>@<version> <field>` backed by FAKE_NPM="<pkg>@<version>=<gitHead> ...".
  const bin = join(cwd, ".bin");
  mkdirSync(bin);
  writeFileSync(
    join(bin, "npm"),
    [
      "#!/bin/sh",
      "for e in $FAKE_NPM; do",
      '  case "$e" in "$2="*) if [ "$3" = gitHead ]; then echo "${e#*=}"; else echo "${2##*@}"; fi; exit 0;; esac',
      "done",
      "exit 1",
      "",
    ].join("\n"),
  );
  chmodSync(join(bin, "npm"), 0o755);
  const env = {
    ...process.env,
    CI: "true",
    FAKE_NPM: "",
    DRY_RUN: "false",
    RN_PACKAGE: RN,
    NITRO_UI_PACKAGE: UI,
    PATH: `${bin}:${process.env.PATH}`,
    GITHUB_OUTPUT: join(cwd, "output"),
  };
  const run = (command, args) =>
    execFileSync(command, args, { cwd, env, encoding: "utf8" });
  mkdirSync(join(cwd, ".changeset"));
  for (const file of ["config.json", "pre.json"]) {
    writeFileSync(
      join(cwd, ".changeset", file),
      readFileSync(join(root, ".changeset", file)),
    );
  }
  mkdirSync(join(cwd, "scripts"));
  writeFileSync(
    join(cwd, "scripts/sync-nitro-ui-version.mjs"),
    readFileSync(join(root, "scripts/sync-nitro-ui-version.mjs")),
  );
  writeFileSync(
    join(cwd, ".yarnrc.yml"),
    `yarnPath: ${JSON.stringify(join(root, ".yarn/releases/yarn-4.18.1.cjs"))}\nnodeLinker: node-modules\n`,
  );
  writeFileSync(
    join(cwd, ".gitignore"),
    "node_modules/\n.yarn/\n.bin/\noutput\n",
  );
  const rootPackage = JSON.parse(readFileSync(join(root, "package.json")));
  writeJson(join(cwd, "package.json"), {
    name: "cookies-test-monorepo",
    private: true,
    workspaces: rootPackage.workspaces,
    packageManager: "yarn@4.18.1",
    scripts: {
      "version-packages": rootPackage.scripts["version-packages"].replace(
        "changeset version",
        `node ${JSON.stringify(join(root, "node_modules/@changesets/cli/bin.js"))} version`,
      ),
    },
  });
  for (const dir of ["packages/react-native", "packages/nitro-ui", "example"]) {
    mkdirSync(join(cwd, dir), { recursive: true });
  }
  setVersion(cwd, version);
  writeJson(join(cwd, "example/package.json"), {
    name: "example",
    version: "0.0.1",
    private: true,
    dependencies: { [RN]: "workspace:*" },
  });
  // The new fixture needs a lockfile before CI's immutable installs can run.
  run("yarn", ["install", "--no-immutable"]);
  run("git", ["init", "-b", "v2"]);
  run("git", ["config", "user.name", "Release test"]);
  run("git", ["config", "user.email", "release@example.com"]);
  const commit = () => {
    run("git", ["add", "."]);
    run("git", ["commit", "-m", "Test fixture"]);
  };
  commit();
  return { cwd, run, commit, env };
}

function setVersion(cwd, version, nitroUiVersion = version) {
  writeJson(join(cwd, "packages/react-native/package.json"), {
    name: RN,
    version,
    peerDependencies: { "react-native-nitro-modules": "1.0.0-alpha.1" },
  });
  writeJson(join(cwd, "packages/nitro-ui/package.json"), {
    name: UI,
    version: nitroUiVersion,
  });
}

const readVersion = (cwd, dir) =>
  JSON.parse(readFileSync(join(cwd, dir, "package.json"))).version;

test("pushes to v2 open the Version PR, publish once it is merged, and pull requests dry-run", () => {
  assert.deepEqual(release.on.push.branches, ["v2"]);
  assert.deepEqual(release.on.pull_request.branches, ["v2"]);
  assert.equal(release.on.workflow_dispatch, undefined);
  const { version, publish } = release.jobs;
  assert.equal(version.if, "github.event_name == 'push'");
  assert.equal(version.outputs.release, "${{ steps.release.outputs.needed }}");
  assert.equal(publish.needs, "version");
  assert.equal(
    publish.if,
    "!cancelled() && (github.event_name == 'pull_request' || (github.ref == 'refs/heads/v2' && needs.version.outputs.release == 'true'))",
  );
  assert.equal(
    publish.env.DRY_RUN,
    "${{ github.event_name == 'pull_request' }}",
  );
  assert.equal(publish.permissions["id-token"], "write");
  const action = version.steps.find((step) =>
    step.uses?.startsWith("changesets/action@"),
  );
  assert.equal(action.with["version-script"], "yarn version-packages");
  assert.equal(action.with.publish, undefined);
  assert.equal(action.with["push-git-tags"], false);
  assert.equal(action.with["create-github-releases"], false);
});

test("both packages publish to the next dist-tag with provenance, and the Release is a prerelease", () => {
  const step = (name) => publishSteps.find((s) => s.name === name);
  for (const name of [
    "Publish the React Native package",
    "Publish the NitroUI package",
  ]) {
    assert.match(
      step(name).run,
      /npm publish --provenance --access public --tag next\n/,
    );
    assert.match(step(name).run, /npm pack --dry-run/);
  }
  assert.match(step("Update npm").run, /npm@11\.5\.1/);
  assert.match(step("Create Release").run, /gh release create .*--prerelease/);
  const specs = publishSteps.indexOf(
    step("Generate the NitroUI package specs"),
  );
  assert.match(publishSteps[specs].run, /bun run specs/);
  assert.ok(specs < publishSteps.indexOf(step("Publish the NitroUI package")));
  assert.equal(
    JSON.stringify(release).includes("NODE_AUTH_TOKEN"),
    false,
    "trusted publishing uses OIDC, not a token",
  );
});

test("the Version PR bumps the prerelease and keeps the NitroUI package in sync", (t) => {
  const { cwd, run, env } = fixture(t);
  writeFileSync(
    join(cwd, ".changeset/fix.md"),
    `---\n"${RN}": patch\n---\n\nFix cookie callbacks.\n`,
  );
  run("yarn", ["version-packages"]);
  assert.equal(readVersion(cwd, "packages/react-native"), "2.0.0-next.1");
  assert.equal(readVersion(cwd, "packages/nitro-ui"), "2.0.0-next.1");
  assert.equal(readVersion(cwd, "example"), "0.0.1");
  assert.match(
    readFileSync(join(cwd, "packages/react-native/CHANGELOG.md"), "utf8"),
    /## 2\.0\.0-next\.1[\s\S]*Fix cookie callbacks/,
  );
  // The Version PR job re-runs an immutable install after versioning.
  execFileSync("yarn", ["install", "--immutable"], { cwd, env });
});

test("a push publishes only when no changesets are pending and npm lacks either package", (t) => {
  const step = release.jobs.version.steps.find((s) => s.id === "release");
  assert.equal(step.if, "steps.changesets.outputs.has-changesets == 'false'");
  const { cwd, env } = fixture(t);
  const run = (npm) => {
    writeFileSync(env.GITHUB_OUTPUT, "");
    const result = spawnSync("bash", ["-c", step.run], {
      cwd,
      env: { ...env, FAKE_NPM: npm },
      encoding: "utf8",
    });
    assert.equal(result.status, 0, result.stdout + result.stderr);
    return readFileSync(env.GITHUB_OUTPUT, "utf8").trim();
  };
  assert.equal(run(""), "needed=true");
  assert.equal(run(`${RN}@2.0.0-next.0=0123abc`), "needed=true");
  assert.equal(
    run(`${RN}@2.0.0-next.0=0123abc ${UI}@2.0.0-next.0=0123abc`),
    "",
  );
});

function runCheck(cwd, env) {
  writeFileSync(env.GITHUB_OUTPUT, "");
  return spawnSync("bash", ["-c", check.run], { cwd, env, encoding: "utf8" });
}

function outputs(env) {
  return Object.fromEntries(
    readFileSync(env.GITHUB_OUTPUT, "utf8")
      .trim()
      .split("\n")
      .map((line) => line.split("=")),
  );
}

test("publish rejects a version already on npm from another commit", (t) => {
  const { cwd, env } = fixture(t);
  const result = runCheck(cwd, {
    ...env,
    FAKE_NPM: `${UI}@2.0.0-next.0=0123abc`,
  });
  assert.equal(result.status, 1, result.stdout);
  assert.match(result.stderr, /already on npm from 0123abc/);
});

test("a dry run tolerates a version already on npm", (t) => {
  const { cwd, env } = fixture(t);
  const result = runCheck(cwd, {
    ...env,
    DRY_RUN: "true",
    FAKE_NPM: `${RN}@2.0.0-next.0=`,
  });
  assert.equal(result.status, 0, result.stdout + result.stderr);
  assert.match(result.stderr, /from an unknown commit/);
  assert.equal(outputs(env).rn_published, "true");
});

test("publish rejects mismatched package versions and stable versions", (t) => {
  const { cwd, env } = fixture(t);
  setVersion(cwd, "2.0.0-next.1", "2.0.0-next.0");
  let result = runCheck(cwd, env);
  assert.equal(result.status, 1, result.stderr);
  assert.match(result.stdout, /Run yarn version-packages/);
  setVersion(cwd, "2.0.0");
  result = runCheck(cwd, env);
  assert.equal(result.status, 1, result.stderr);
  assert.match(result.stdout, /not a prerelease version/);
});

test("publish rejects a tag on another commit or without both packages on npm", (t) => {
  const { cwd, run, commit, env } = fixture(t);
  run("git", ["tag", "v2.0.0-next.1"]);
  setVersion(cwd, "2.0.0-next.1");
  commit();
  let result = runCheck(cwd, env);
  assert.equal(result.status, 1, result.stderr);
  assert.match(result.stdout, /already exists on another commit/);
  run("git", ["tag", "-f", "v2.0.0-next.1"]);
  const head = run("git", ["rev-parse", "HEAD"]).trim();
  result = runCheck(cwd, { ...env, FAKE_NPM: `${RN}@2.0.0-next.1=${head}` });
  assert.equal(result.status, 1, result.stderr);
  assert.match(result.stdout, /npm does not have both packages/);
});

test("a dry run tolerates the released tag on an older commit", (t) => {
  const { cwd, run, commit, env } = fixture(t);
  run("git", ["tag", "v2.0.0-next.1"]);
  setVersion(cwd, "2.0.0-next.1");
  commit();
  const result = runCheck(cwd, {
    ...env,
    DRY_RUN: "true",
    FAKE_NPM: `${RN}@2.0.0-next.1=0123abc ${UI}@2.0.0-next.1=0123abc`,
  });
  assert.equal(result.status, 0, result.stdout + result.stderr);
  assert.equal(outputs(env).tagged, "true");
});

test("publish resumes a partial release when npm's gitHead matches HEAD", (t) => {
  const { cwd, run, env } = fixture(t);
  const head = run("git", ["rev-parse", "HEAD"]).trim();
  const resumed = runCheck(cwd, {
    ...env,
    FAKE_NPM: `${RN}@2.0.0-next.0=${head}`,
  });
  assert.equal(resumed.status, 0, resumed.stdout + resumed.stderr);
  assert.deepEqual(outputs(env), {
    version: "2.0.0-next.0",
    rn_published: "true",
    nitro_ui_published: "false",
    tagged: "false",
  });
  run("git", ["tag", "v2.0.0-next.0"]);
  const both = `${RN}@2.0.0-next.0=${head} ${UI}@2.0.0-next.0=${head}`;
  const tagged = runCheck(cwd, { ...env, FAKE_NPM: both });
  assert.equal(tagged.status, 0, tagged.stdout + tagged.stderr);
  assert.equal(outputs(env).tagged, "true");
});

test("completed release steps are skipped on resume", () => {
  const step = (name) => publishSteps.find((s) => s.name === name);
  assert.equal(
    step("Publish the React Native package").if,
    "steps.version.outputs.rn_published != 'true'",
  );
  assert.equal(
    step("Publish the NitroUI package").if,
    "steps.version.outputs.nitro_ui_published != 'true'",
  );
  assert.equal(
    step("Create tag").if,
    "steps.version.outputs.tagged != 'true'",
  );
  assert.match(step("Create Release").run, /gh release view/);
});

test("release notes contain only the current version and install both packages", (t) => {
  const { cwd, run, commit, env } = fixture(t);
  run("git", ["tag", "v2.0.0-next.0"]);
  setVersion(cwd, "2.0.0-next.1");
  writeFileSync(
    join(cwd, "packages/react-native/CHANGELOG.md"),
    `# ${RN}\n\n## 2.0.0-next.1\n\n### Patch Changes\n\n- Fix cookie callbacks.\n\n## 2.0.0-next.0\n\nOld release notes.\n`,
  );
  commit();
  const generated = spawnSync(
    "bash",
    ["-c", notes.run.replaceAll("${{ github.repository }}", "owner/repo")],
    { cwd, encoding: "utf8", env: { ...env, VERSION: "2.0.0-next.1" } },
  );
  assert.equal(generated.status, 0, generated.stderr);
  const body = readFileSync(join(cwd, "release_notes.md"), "utf8");
  assert.match(body, /Fix cookie callbacks/);
  assert.doesNotMatch(body, /Old release notes/);
  assert.match(
    body,
    /npm install @nitro-cookies\/react-native@2\.0\.0-next\.1 react-native-nitro-modules@1\.0\.0-alpha\.1 nitro-core@1\.0\.0-alpha\.1/,
  );
  assert.match(body, /bun add @nitro-cookies\/nitro-ui@2\.0\.0-next\.1/);
  assert.match(body, /compare\/v2\.0\.0-next\.0\.\.\.v2\.0\.0-next\.1/);
});
