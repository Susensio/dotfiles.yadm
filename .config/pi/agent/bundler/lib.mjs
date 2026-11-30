// Shared helpers for screen.mjs and bundle.mjs.
// The screen and the bundle must use identical esbuild arguments, including any
// per-verdict externals, or the screen would be measuring a different graph than
// the one that ships.
//
// "Clean" means "none of the constructs below are present", not "provably safe":
// a hazard reached through an alias (`new (await import("worker_threads")).Worker`,
// a pooled worker library) is outside what this scan can see.

import { createHash } from "node:crypto";
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync } from "node:fs";
import { homedir, tmpdir } from "node:os";
import { isAbsolute, join } from "node:path";

export const AGENT_DIR = process.env.PI_CODING_AGENT_DIR || join(homedir(), ".config/pi/agent");
export const NPM_DIR = join(AGENT_DIR, "npm");
export const MODULES_DIR = join(NPM_DIR, "node_modules");
export const PATCH_DIR = join(AGENT_DIR, "patches");
// Ours, and only ours: upstream packages already ship a dist/ of their own
// (pi-usage declares ./dist/index.ts as its entry), so reverting must never
// remove a directory this tool did not create.
export const STATE_DIR = ".pi-bundler";
// Written into the state dir so a revert can tell our directory from one an
// upstream package happened to ship under the same name.
export const MARKER = "owner";
export const VERDICTS_PATH = new URL("./verdicts.json", import.meta.url).pathname;

// Pi supplies these to extensions as virtual modules; they must never be inlined.
// `typebox` (and its subpaths) joined them in pi 1.5.0, which maps it, and the legacy
// `@sinclair/typebox`, to its own copy; esbuild cannot resolve it from node_modules.
export const ESBUILD_EXTERNALS = [
  "--external:@earendil-works/*",
  "--external:@mariozechner/*",
  "--external:typebox",
  "--external:@sinclair/typebox",
];

// `alias` maps a specifier prefix to a path relative to the package, for
// `package.json` "imports" targets esbuild will not resolve (extensionless).
export function esbuildArgs(entry, outfile, metafile, externals = [], alias = {}, pkgDir = MODULES_DIR) {
  return [
    entry,
    "--bundle",
    "--format=esm",
    "--platform=node",
    // node platform defaults to main,module: UMD builds (jsonc-parser) keep relative require()s esbuild cannot inline.
    "--main-fields=module,main",
    "--target=node22",
    `--outfile=${outfile}`,
    `--metafile=${metafile}`,
    "--log-level=error",
    ...ESBUILD_EXTERNALS,
    ...externals.map((e) => `--external:${e}`),
    ...Object.entries(alias).map(([from, to]) => `--alias:${from}=${join(pkgDir, to)}`),
  ];
}

// verdicts.json keys become path components under node_modules, so they are
// validated before any filesystem mutation rather than trusted.
export const PACKAGE_NAME = /^(@[a-z0-9-~][a-z0-9-._~]*\/)?[a-z0-9-~][a-z0-9-._~]*$/i;

export function isInstalled(name) {
  return statSync(join(MODULES_DIR, name), { throwIfNoEntry: false })?.isDirectory() === true;
}

// esbuild is not installed by pi; mise/conf.d/lsp.toml puts it on PATH.
export function findEsbuild() {
  const override = process.env.PI_BUNDLER_ESBUILD;
  if (override && existsSync(override)) return override;
  const which = spawnSync("sh", ["-c", "command -v esbuild"], { encoding: "utf8" });
  if (which.status === 0 && which.stdout.trim()) return which.stdout.trim();
  return null;
}

export function readJson(path) {
  return JSON.parse(readFileSync(path, "utf8"));
}

// Packages pi actually loads: settings.json is authoritative, not the node_modules listing.
// A version or range suffix is stripped, because pi resolves the installed path
// from the name alone.
export function enabledPackages() {
  const settings = readJson(join(AGENT_DIR, "settings.json"));
  const out = [];
  for (const p of settings.packages ?? []) {
    const source = typeof p === "string" ? p : p.source;
    if (source.startsWith("npm:")) out.push(source.slice(4).replace(/@[^@/]*$/, ""));
  }
  return out;
}

// Resolve every extension entry a package declares, mirroring pi's own manifest read.
// Once bundled, the installed manifest names our artifact instead; the screen must
// judge the pristine graph and a rebuild must start from it, so that copy wins
// whenever it exists.
export function packageEntries(name) {
  const base = join(MODULES_DIR, name);
  if (!statSync(base, { throwIfNoEntry: false })?.isDirectory()) return null;
  const pj = join(base, "package.json");
  if (!existsSync(pj)) return null;
  const current = readJson(pj).pi?.extensions ?? [];
  const pristinePath = join(base, STATE_DIR, "manifest.json.orig");
  const manifest = existsSync(pristinePath) ? readJson(pristinePath).pi?.extensions ?? [] : current;
  const entries = manifest
    .map((rel) => join(base, rel.replace(/^\.\//, "")))
    .filter((p) => existsSync(p));
  return {
    dir: base,
    manifest,
    current,
    bundled: current.some((e) => e.includes(STATE_DIR)),
    marker: existsSync(join(base, STATE_DIR, MARKER)),
    pristinePath,
    entries,
  };
}

// Patches a package carries, with whether each is applied. A bundle is built from
// the patched source (patches run first), so a patched package may be bundled only
// while every patch is in; a missing one would be baked out of the bundle.
export function patchState(name) {
  const files = [];
  const unapplied = [];
  if (!existsSync(PATCH_DIR)) return { files, unapplied };
  for (const dir of readdirSync(PATCH_DIR)) {
    const target = join(PATCH_DIR, dir, "target");
    const marker = join(PATCH_DIR, dir, "marker");
    if (!existsSync(target)) continue;
    for (const file of readFileSync(target, "utf8").trim().split("\n")) {
      const m = file.match(/node_modules\/(@[^/]+\/[^/]+|[^@/][^/]*)\//);
      if (m?.[1] !== name) continue;
      files.push(file);
      const applied =
        existsSync(file) && existsSync(marker) && readFileSync(file, "utf8").includes(readFileSync(marker, "utf8").trim());
      if (!applied) unapplied.push(dir);
    }
  }
  return { files: files.sort(), unapplied };
}

// Identifies the patched sources a bundle was built from, so a patch applied or
// refreshed after the build makes the bundle stale instead of silently shadowing it.
export function patchStamp(name) {
  const h = createHash("sha256");
  for (const f of patchState(name).files) h.update(f).update(existsSync(f) ? readFileSync(f) : "");
  return h.digest("hex");
}

export const HAZARDS = [
  { kind: "import.meta.url", re: /\bimport\.meta\.url\b/ },
  { kind: "import.meta.dirname/filename", re: /\bimport\.meta\.(dirname|filename)\b/ },
  { kind: "__dirname/__filename", re: /\b(__dirname|__filename)\b/ },
  { kind: "createRequire", re: /\bcreateRequire\s*\(/ },
  // Quoted and terminated, so "`.node-version`" is not mistaken for an addon.
  { kind: "asset: .wasm", re: /["'`][^"'`]*\.wasm["'`]/ },
  { kind: "asset: .node", re: /["'`][^"'`]*\.node["'`]/ },
  { kind: "new Worker", re: /new\s+Worker\s*\(/ },
];

// A bare package specifier still resolves upward from <pkg>/dist/, so only
// path-shaped arguments make these calls bundling-relative.
export function classifyDynamicCall(line) {
  const m = line.match(/\b(require|import)\s*\(\s*(["'`])([^"'`]*)\2/);
  if (!m) return null;
  const spec = m[3];
  if (spec.startsWith(".") || spec.startsWith("/")) return "path (breaks)";
  return "bare specifier (survives)";
}

export function scanSource(src) {
  const hits = [];
  src.split("\n").forEach((line, i) => {
    // Comments are not executable, and minified bundles carry prose in them.
    const t = line.trim();
    if (t.startsWith("//") || t.startsWith("*") || t.startsWith("/*")) return;
    for (const h of HAZARDS) {
      // Counted per occurrence, not per line: a minified dependency is one long
      // line, and a second occurrence there is new evidence.
      const n = line.match(new RegExp(h.re.source, "g"))?.length ?? 0;
      if (n > 0) hits.push({ line: i + 1, kind: h.kind, count: n, text: t.slice(0, 140) });
    }
    if (/\b(require|import)\s*\(\s*[^"'`)\s]/.test(line)) {
      hits.push({
        line: i + 1,
        kind: "dynamic require/import",
        text: line.trim().slice(0, 140),
        note: classifyDynamicCall(line) ?? "non-literal specifier (unresolvable at bundle time)",
      });
    }
  });
  return hits;
}

// esbuild wraps a lazily imported module in `var init_x = __esm({ async "path"() {...} })`
// when its graph has top-level await. Calling an init that is still running returns
// its pending promise, so two inits that await each other never settle. Returns
// each such cycle as a list of module paths, found as strongly connected components
// of the awaited-init graph.
export function awaitedInitCycles(code) {
  const paths = new Map();
  const deps = new Map();
  let cur = null;
  for (const line of code.split("\n")) {
    const start = line.match(/^var (init_\w+) = __esm\(\{/);
    if (start) {
      cur = start[1];
      deps.set(cur, new Set());
      continue;
    }
    if (!cur) continue;
    // The init's own path is the first line after its opening brace.
    if (!paths.has(cur)) paths.set(cur, line.match(/^\s+(?:async )?"([^"]+)"\(\)/)?.[1] ?? cur);
    for (const [, dep] of line.matchAll(/\bawait (init_\w+)\(\)/g)) if (dep !== cur) deps.get(cur).add(dep);
    if (line.startsWith("});")) cur = null;
  }

  // Iterative Tarjan: bundles inline hundreds of modules.
  const index = new Map();
  const low = new Map();
  const stack = [];
  const onStack = new Set();
  const cycles = [];
  let next = 0;
  for (const root of deps.keys()) {
    if (index.has(root)) continue;
    const work = [[root, [...deps.get(root)]]];
    index.set(root, next);
    low.set(root, next++);
    stack.push(root);
    onStack.add(root);
    while (work.length > 0) {
      const [v, pending] = work[work.length - 1];
      const w = pending.pop();
      if (w !== undefined) {
        if (!deps.has(w)) continue;
        if (!index.has(w)) {
          index.set(w, next);
          low.set(w, next++);
          stack.push(w);
          onStack.add(w);
          work.push([w, [...deps.get(w)]]);
        } else if (onStack.has(w)) {
          low.set(v, Math.min(low.get(v), index.get(w)));
        }
        continue;
      }
      work.pop();
      if (work.length > 0) {
        const parent = work[work.length - 1][0];
        low.set(parent, Math.min(low.get(parent), low.get(v)));
      }
      if (low.get(v) !== index.get(v)) continue;
      const component = [];
      let w2;
      do {
        w2 = stack.pop();
        onStack.delete(w2);
        component.push(paths.get(w2) ?? w2);
      } while (w2 !== v);
      if (component.length > 1) cycles.push(component.sort());
    }
  }
  return cycles;
}

// Build the graph once, for both the screen and the bundle.
export function analyze(esbuild, entry, externals = [], alias = {}, pkgDir = MODULES_DIR) {
  // Probe output goes to a temp dir: it is ours, but node_modules is not the
  // place to leave it.
  const dir = mkdtempSync(join(tmpdir(), "pi-bundler-"));
  const out = join(dir, "probe.mjs");
  const meta = join(dir, "probe.json");
  // Fixed cwd so metafile input paths resolve deterministically.
  const r = spawnSync(esbuild, esbuildArgs(entry, out, meta, externals, alias, pkgDir), {
    encoding: "utf8",
    cwd: MODULES_DIR,
  });
  if (r.status !== 0) {
    rmSync(dir, { recursive: true, force: true });
    return { ok: false, error: (r.stderr || r.stdout || "").trim().split("\n").slice(0, 4).join("\n") };
  }
  const inputs = Object.keys(readJson(meta).inputs).map((p) =>
    isAbsolute(p) ? p : join(MODULES_DIR, p),
  );
  // The probe is built with the bundle's own arguments, so its code is the artifact.
  const cycles = awaitedInitCycles(readFileSync(out, "utf8"));
  rmSync(dir, { recursive: true, force: true });
  return { ok: true, inputs, cycles };
}

// Whose code a hit lives in is context for the reviewer, not a gate: inlined
// dependency code is relocated by bundling exactly like the package's own.
function isOwnSource(input, pkgDir) {
  if (!input.startsWith(pkgDir + "/")) return false;
  return !input.slice(pkgDir.length).includes("/node_modules/");
}

function label(input) {
  return input.startsWith(MODULES_DIR + "/") ? input.slice(MODULES_DIR.length + 1) : input;
}

// Occurrence counts belong in the key: a second hit of a known kind in a known
// file is new evidence, and a set of file:kind alone would not notice it.
export function hitKinds(hits) {
  const counts = new Map();
  for (const h of hits) {
    const k = `${h.file}:${h.kind}`;
    counts.set(k, (counts.get(k) ?? 0) + (h.count ?? 1));
  }
  return [...counts].map(([k, n]) => `${k}×${n}`);
}

// Classify every enabled package through the gates, in memory. bundle.mjs calls
// this itself so the gate cannot be skipped by invoking it directly, and the
// graph cannot change between screening and building.
// Fails closed: a package with a hazard and no matching verdict is a problem.
export function screenAll(esbuild) {
  const verdicts = existsSync(VERDICTS_PATH) ? readJson(VERDICTS_PATH) : {};
  const report = {};
  const problems = [];

  for (const name of enabledPackages()) {
    const found = packageEntries(name);
    if (!found) {
      report[name] = { gate: "absent", detail: "not installed" };
      continue;
    }
    const { unapplied } = patchState(name);
    if (unapplied.length > 0) {
      report[name] = { gate: "P", decision: "skip", detail: `patch not applied: ${unapplied.join(", ")}` };
      continue;
    }
    if (found.entries.length === 0) {
      report[name] = { gate: "A", decision: "skip", detail: "manifest declares no existing entry" };
      continue;
    }

    const verdict = verdicts[name];
    // The same externals the bundle would use, so the screen measures the graph
    // that actually ships.
    const a = analyze(esbuild, found.entries[0], verdict?.externals ?? [], verdict?.alias ?? {}, found.dir);
    if (!a.ok) {
      report[name] = { gate: "A", decision: "skip", detail: a.error };
      continue;
    }
    // Ahead of the verdict check: a recorded verdict cannot approve a deadlock.
    if (a.cycles.length > 0) {
      const detail = `awaited init cycle: ${a.cycles.map((c) => c.join(" <-> ")).join("; ")}`;
      report[name] = { gate: "C", decision: "skip", modules: a.inputs.length, detail };
      continue;
    }

    const hits = [];
    for (const input of a.inputs) {
      // Built JS that ships as-is is still inlined; scan everything that is.
      let src;
      try {
        src = readFileSync(input, "utf8");
      } catch {
        continue;
      }
      for (const h of scanSource(src)) {
        hits.push({ file: label(input), own: isOwnSource(input, found.dir), ...h });
      }
    }

    const kinds = hitKinds(hits);
    if (hits.length > 0 && !verdict) problems.push(name);
    if (verdict?.decision === "bundle") {
      const recorded = new Set(verdict.reviewedKinds ?? []);
      if (kinds.some((k) => !recorded.has(k))) problems.push(name);
      // A hazard can be inert only because something else is absent. Recording
      // that absence mechanically beats a comment saying so.
      for (const need of verdict.reopenIf?.installed ?? []) {
        if (isInstalled(need)) problems.push(name);
      }
    }

    report[name] = {
      gate: hits.length === 0 ? "clean" : "B",
      modules: a.inputs.length,
      decision: verdict?.decision ?? (hits.length === 0 ? "bundle" : "unjudged"),
      reason: verdict?.reason,
      hits,
      kinds,
    };
  }

  return { report, problems: [...new Set(problems)] };
}

export { execFileSync };
