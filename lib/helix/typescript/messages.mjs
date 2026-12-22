// LSP and DAP use the same byte-counted framing.
export function readMessages(input, handle) {
  let buffer = Buffer.alloc(0);
  let length;
  input.on("data", (chunk) => {
    buffer = buffer.length ? Buffer.concat([buffer, chunk]) : chunk;
    for (;;) {
      if (length === undefined) {
        const start = buffer.indexOf("\r\n\r\n");
        if (start < 0) return;
        const header = buffer.toString("ascii", 0, start);
        const size = header.match(/^Content-Length:\s*(\d+)\s*$/im);
        if (!size) throw new Error("Missing Content-Length");
        length = Number(size[1]);
        buffer = buffer.subarray(start + 4);
      }
      if (buffer.length < length) return;
      const message = JSON.parse(buffer.toString("utf8", 0, length));
      buffer = buffer.subarray(length);
      length = undefined;
      handle(message);
    }
  });
}

export function send(output, message) {
  if (!output.writable) return;
  const json = JSON.stringify(message);
  output.write("Content-Length: " + Buffer.byteLength(json) + "\r\n\r\n" + json);
}
