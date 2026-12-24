#!/usr/bin/env node
// fix-arabic-text [file] [--sql table.column]
// Prints the repaired text. What happened to it goes to stderr, so the output can be sent to a file.
import { readFileSync } from "node:fs";
import { decodeFile, fixFile, sqlFor } from "./index.js";

const args = process.argv.slice(2);
if (args.includes("-h") || args.includes("--help")) {
  console.log(`fix-arabic-text [file]                     print the file with its Arabic repaired, as UTF-8
fix-arabic-text [file] --sql table.column  print the SQL that repairs a column holding this text
fix-arabic-text --bom [file]               start with the mark Excel needs to open a CSV file as UTF-8
Without a file it reads standard input.`);
  process.exit(0);
}
const at = args.indexOf("--sql");
const target = at < 0 ? null : args.splice(at, 2)[1];
const bom = args.includes("--bom");
const file = args.find((a) => a !== "--bom");
if (at >= 0 && !/^[^.]+\.[^.]+$/.test(target ?? "")) { console.error("--sql needs a table and a column: --sql wp_posts.post_title"); process.exit(2); }

const { text, table } = decodeFile(new Uint8Array(readFileSync(file ?? 0)));
const fixed = fixFile(text);
const NAMES = { win1252: "Windows-1252", win1256: "Windows-1256", mac: "Mac Roman", dos437: "CP437", dos850: "CP850", dos720: "CP720", iso6: "ISO-8859-6" };
const said = fixed.steps.map((s) => (s.kind === "utf8" ? `UTF-8 read as ${NAMES[s.as]}` : "as" in s ? `${NAMES[s.kind]} read as ${NAMES[s.as]}` : s.kind));
if (table === "windows-1256") said.unshift("saved as Windows-1256");
console.error(said.length ? said.join(", then ") : "nothing to repair");
if (fixed.guessed) console.error(`${fixed.guessed} letter(s) had lost a byte and were filled in; check them`);
if (fixed.lost) console.error(`${fixed.lost} place(s) hold ??? or \uFFFD; those letters were never saved`);

if (target) {
  const query = sqlFor(fixed.steps, ...target.split("."));
  if (!query) { console.error("a database can't repair this kind with one query"); process.exit(1); }
  console.log(query);
} else process.stdout.write((bom ? "\uFEFF" : "") + fixed.text.replace(/^\uFEFF/, ""));
