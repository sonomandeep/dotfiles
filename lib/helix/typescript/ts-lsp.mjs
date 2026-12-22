// Helix 25.07 expects pushed diagnostics. TypeScript 7 requires a request.
// Pass through unchanged once the editor advertises diagnostic requests.
import { spawn } from "node:child_process";
import { readMessages, send } from "./messages.mjs";

const server = spawn("tsc", ["--lsp", "--stdio"], { stdio: ["pipe", "pipe", "inherit"] });
const toServer = (msg) => send(server.stdin, msg);
const toEditor = (msg) => send(process.stdout, msg);
const documents = new Map();
const pending = new Map();
let bridge = false;
let next = 0;

function schedule(uri, version, retry = 0) {
  clearTimeout(documents.get(uri)?.timer);
  const doc = { uri, version, retry };
  documents.set(uri, doc);
  doc.timer = setTimeout(() => {
    const id = "hx-ts-" + ++next;
    pending.set(id, doc);
    toServer({
      jsonrpc: "2.0",
      id,
      method: "textDocument/diagnostic",
      params: { textDocument: { uri }, identifier: "typescript" },
    });
  }, 120);
}

function refresh() {
  for (const { uri, version } of documents.values()) schedule(uri, version);
}

function close(uri) {
  clearTimeout(documents.get(uri)?.timer);
  documents.delete(uri);
}

readMessages(process.stdin, (msg) => {
  const { method, params } = msg;
  if (method === "initialize") {
    const caps = params.capabilities;
    bridge = !caps.textDocument?.diagnostic;
    if (bridge) {
      caps.textDocument ??= {};
      caps.textDocument.diagnostic = { dynamicRegistration: false };
      caps.workspace ??= {};
      caps.workspace.diagnostics = { refreshSupport: true };
    }
  }
  toServer(msg);
  if (!bridge) return;
  if (method === "textDocument/didOpen" || method === "textDocument/didChange") {
    schedule(params.textDocument.uri, params.textDocument.version);
  } else if (method === "textDocument/didSave") {
    refresh();
  } else if (method === "textDocument/didClose") {
    close(params.textDocument.uri);
  } else if (method === "shutdown" || method === "exit") {
    for (const uri of documents.keys()) close(uri);
  }
});

readMessages(server.stdout, (msg) => {
  if (bridge && msg.method === "workspace/diagnostic/refresh") {
    toServer({ jsonrpc: "2.0", id: msg.id, result: null });
    refresh();
    return;
  }
  if (!msg.method && pending.has(msg.id)) {
    const doc = pending.get(msg.id);
    pending.delete(msg.id);
    const { uri, version } = doc;
    if (documents.get(uri) !== doc) return;
    if (msg.result?.kind === "full") {
      toEditor({
        jsonrpc: "2.0",
        method: "textDocument/publishDiagnostics",
        params: { uri, version, diagnostics: msg.result.items },
      });
    } else if (doc.retry < 3 && [-32802, -32801].includes(msg.error?.code)) {
      schedule(uri, version, doc.retry + 1);
    } else if (msg.error) console.error(msg.error.message);
    return;
  }
  toEditor(msg);
});

process.stdin.on("end", () => server.stdin.end());
for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) process.on(signal, () => server.kill());
server.on("close", (code) => process.exit(code ?? 0));
