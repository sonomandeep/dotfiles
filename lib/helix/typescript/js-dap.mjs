// Bridge the two-stage Node launch in Helix 25.07 and Microsoft's js-debug.
// Helix blocks on the nested launch until it receives a reply, while js-debug
// needs Helix to configure that target first. The nested session resumes when both sides have initialized.
import { createServer, createConnection } from "node:net";
import { mkdtempSync, rmdirSync, unlinkSync } from "node:fs";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { readMessages, send } from "./messages.mjs";

const port = Number(process.argv[2]);
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error("Invalid debug port");
const directory = mkdtempSync(join(tmpdir(), "hx-"));
const socket = join(directory, "dap");
// The helper is symlinked. The verified Microsoft release stays outside Git.
const adapter = join(homedir(), ".local/share/helix/typescript/js-debug/src/dapDebugServer.js");
process.on("exit", () => {
  try {
    unlinkSync(socket);
  } catch {}
  try {
    rmdirSync(directory);
  } catch {}
});
for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) process.on(signal, () => process.exit());

// Keep the private js-debug endpoint and the loopback listener in one process.
process.argv = [process.execPath, adapter, socket];
await import(pathToFileURL(adapter).href);
let sessions = 0;
const startup = setTimeout(() => process.exit(1), 30000);
createServer((client) => {
  clearTimeout(startup);
  sessions++;
  const backend = createConnection(socket);
  const breakpoints = new Map();
  let launch;
  let initialized = false;
  let acknowledged = false;
  function resumeLaunch() {
    if (initialized && launch !== undefined && !acknowledged) {
      acknowledged = true;
      send(client, {
        seq: 0,
        type: "response",
        request_seq: launch,
        command: "launch",
        success: true,
        body: {},
      });
    }
  }
  client.on("close", () => {
    backend.destroy();
    if (--sessions === 0) process.exit();
  });
  backend.on("close", () => client.end());
  client.on("error", () => client.destroy());
  backend.on("error", (err) => {
    console.error(err.message);
    client.destroy();
  });
  readMessages(client, (m) => {
    if (m.type === "request" && m.command === "launch" && m.arguments?.__pendingTargetId)
      launch = m.seq;
    if (m.type === "request" && m.command === "setBreakpoints")
      breakpoints.set(m.seq, m.arguments?.breakpoints ?? []);
    send(backend, m);
    resumeLaunch();
  });
  readMessages(backend, (m) => {
    // This Helix version has no loaded-sources view and logs each library as a warning.
    if (m.type === "event" && m.event === "loadedSource") return;
    // Helix moves provisional breakpoints without line numbers to line 1.
    if (m.type === "response" && breakpoints.has(m.request_seq)) {
      const requested = breakpoints.get(m.request_seq);
      breakpoints.delete(m.request_seq);
      m.body?.breakpoints?.forEach((point, i) => {
        point.line ??= requested[i]?.line;
      });
    }
    if (m.type === "event" && m.event === "initialized") {
      if (initialized) return;
      initialized = true;
      resumeLaunch();
    } else if (acknowledged && m.type === "response" && m.request_seq === launch) {
      if (!m.success) {
        send(client, {
          seq: m.seq,
          type: "event",
          event: "output",
          body: { category: "stderr", output: (m.message || "Node launch failed") + "\n" },
        });
        client.end();
      }
      return;
    }
    send(client, m);
  });
}).listen(port, "127.0.0.1");
