// Prints "<session_id> <stop_hook_active>" from a Claude Code hook payload on
// stdin. The project hooks use it to key per-session state files.
import process from "node:process";

let raw = "";
process.stdin.setEncoding("utf8");
for await (const chunk of process.stdin) {
  raw += chunk;
}
let session = "unknown";
let active = false;
try {
  const input = JSON.parse(raw);
  if (/^[A-Za-z0-9-]+$/.test(input.session_id ?? "")) {
    session = input.session_id;
  }
  active = input.stop_hook_active === true;
} catch {
  // Malformed input keeps the defaults.
}
process.stdout.write(`${session} ${active}\n`);
