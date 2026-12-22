// Rebuild script files from "MLSX|run|path|index|hex" lines printed into the Studio log.
// usage: node export_from_log.js <run id> <output dir>
const fs = require("fs");
const path = require("path");
const [run, outDir] = process.argv.slice(2);
const logDir = path.join(process.env.LOCALAPPDATA, "Roblox", "logs");
const files = fs.readdirSync(logDir)
  .filter((f) => f.endsWith(".log"))
  .map((f) => ({ f, t: fs.statSync(path.join(logDir, f)).mtimeMs }))
  .sort((a, b) => b.t - a.t)
  .slice(0, 12);
const chunks = {};
let ended = false;
for (const { f } of files) {
  const text = fs.readFileSync(path.join(logDir, f), "utf8");
  if (!text.includes("MLSX|" + run + "|")) continue;
  for (const line of text.split(/\r?\n/)) {
    const i = line.indexOf("MLSX|" + run + "|");
    if (i < 0) continue;
    const parts = line.slice(i).trim().split("|");
    if (parts[2] === "END") { ended = true; continue; }
    const [, , file, index, hex] = parts;
    (chunks[file] = chunks[file] || {})[Number(index)] = hex;
  }
}
if (!ended) { console.log("END marker not found; the log may not be flushed yet"); }
for (const [file, byIndex] of Object.entries(chunks)) {
  const n = Math.max(...Object.keys(byIndex).map(Number));
  let hex = "";
  for (let k = 1; k <= n; k++) {
    if (byIndex[k] === undefined) { console.log("MISSING chunk", file, k); process.exitCode = 1; }
    hex += byIndex[k] || "";
  }
  const buf = Buffer.from(hex, "hex");
  let h = 0;
  for (const b of buf) h = (h * 31 + b) % 2147483647;
  const target = path.join(outDir, file);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, buf);
  console.log(file, buf.length, h, n);
}
