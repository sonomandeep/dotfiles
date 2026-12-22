// Pick a TypeScript formatter from the nearest package or workspace.
// No package-manager downloads or project scripts during a save.
import { existsSync, readFileSync, readdirSync } from "node:fs";
import { basename, dirname, isAbsolute, join, resolve } from "node:path";
import { homedir } from "node:os";
import { spawnSync } from "node:child_process";

// Helix runs the formatter in the file's directory but passes a buffer name
// relative to the editor's original working directory.
const buffer = process.argv[2];
const file = isAbsolute(buffer) ? buffer : resolve(basename(buffer));
const input = readFileSync(0);
const dirs = [];
for (let d = dirname(file); d !== dirname(d) && d !== homedir(); d = dirname(d)) {
  if (!existsSync(d)) continue;
  dirs.push(d);
  if (existsSync(join(d, ".git"))) break;
}

function preference(d) {
  const pkg = join(d, "package.json");
  const meta = existsSync(pkg) ? JSON.parse(readFileSync(pkg, "utf8")) : {};
  const deps = { ...meta.dependencies, ...meta.devDependencies };
  const names = readdirSync(d);
  // Read format scripts only as a signal, never execute them.
  const choice = [meta.scripts?.format, meta.scripts?.fmt, meta.scripts?.["format:check"]]
    .join(" ")
    .match(/\b(prettier|biome|oxfmt|vp(?=\s+fmt))\b/);
  if (choice) return choice[1];
  if (names.some((n) => /^biome\.jsonc?$/.test(n))) return "biome";
  if (meta.prettier || names.some((n) => /^(?:\.prettierrc|prettier\.config)(?:\.|$)/.test(n)))
    return "prettier";
  if (names.some((n) => /^(?:\.oxfmtrc|oxfmt\.config)(?:\.|$)/.test(n))) return "oxfmt";
  if (deps["vite-plus"]) return "vp";
  if (deps["@biomejs/biome"]) return "biome";
  if (deps.prettier) return "prettier";
  if (deps.oxfmt) return "oxfmt";
}

function format() {
  let tool;
  let cwd = dirname(file);
  for (const dir of dirs) {
    tool = preference(dir);
    if (tool) {
      cwd = dir;
      break;
    }
  }
  const command = tool ?? "oxfmt";
  const binary = dirs.map((dir) => join(dir, "node_modules", ".bin", command)).find(existsSync);
  // Don't rewrite a project with an unrelated formatter before dependencies are installed.
  if (tool && !binary) return input;
  const args =
    command === "biome"
      ? ["format", "--stdin-file-path", file]
      : command === "vp"
        ? ["fmt", "--stdin-filepath", file]
        : ["--stdin-filepath", file];
  const result = spawnSync(binary ?? "oxfmt", args, {
    cwd,
    input,
    maxBuffer: 32 * 1024 * 1024,
    timeout: 10000,
    env: { ...process.env, NO_COLOR: "1" },
  });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    process.stderr.write(result.stderr);
    process.exitCode = 1;
    return input;
  }
  return result.stdout.length ? result.stdout : input;
}
process.stdout.write(format());
