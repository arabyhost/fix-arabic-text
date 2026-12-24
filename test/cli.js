import { execFileSync, spawnSync } from "node:child_process";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { garble } from "../index.js";

const dir = mkdtempSync(join(tmpdir(), "arabic-"));
const file = (name, data) => { const p = join(dir, name); writeFileSync(p, data); return p; };
const run = (...args) => spawnSync(process.execPath, ["cli.js", ...args], { encoding: "utf8" });
let wrong = 0;
const check = (what, ok) => { if (!ok) { wrong++; console.log("WRONG", what); } };

const csv = "الاسم,المدينة\nسارة,القاهرة\n";
const a = run("--bom", file("a.csv", garble(csv, "win1256")));
check("a CSV file Excel damaged", a.stdout === "\uFEFF" + csv && a.stderr.includes("UTF-8 read as Windows-1256"));
const b = run(file("b.srt", Buffer.from([0xe3, 0xd1, 0xcd, 0xc8, 0xc7])));
check("an old subtitle file", b.stdout === "مرحبا" && b.stderr.includes("saved as Windows-1256"));
const c = run(file("c.txt", garble("السلام عليكم", "win1252")), "--sql", "wp_posts.post_title");
check("SQL", c.stdout.includes("UPDATE `wp_posts`") && c.status === 0);
check("SQL without a column", run(join(dir, "c.txt"), "--sql", "wp_posts").status === 2);
check("standard input", execFileSync(process.execPath, ["cli.js"], { input: "plain", encoding: "utf8", stdio: ["pipe", "pipe", "ignore"] }) === "plain");
console.log(`command line: ${wrong} wrong`);
process.exitCode = wrong ? 1 : 0;
