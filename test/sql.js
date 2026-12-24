// Writes SQL that fills tables with good and damaged rows, repairs them with the query sqlFor() makes,
// and lists every row that isn't what it should be. Usage: node test/sql.js | mysql -N test
import { fix, garble, sqlFor } from "../index.js";

const damaged = ["السلام عليكم", "أحمد على 010", "فاتورة رقم ٢٥ — شكرًا", "لا تحذف الملف؛ احفظه؟ نعم، الآن", "ءآأؤإئابةتثجحخدذرزسشصضطظعغـفقكلمنهوىي ًٌٍَُِّْ"];
const old = ["السلام عليكم", "أحمد على 010", "لا تحذف الملف؛ احفظه؟ نعم، الآن", "أهلا وسهلا بكم"];
const good = ["سليم تمامًا", "Café résumé", "plain", "قطعة ط، ظ؟", "👍 تم", "", "à", "Ø", "هل وصل؟ yes?"];
const kinds = {
  utf8_as_latin1: [damaged, (x) => garble(x, "win1252")],
  twice: [damaged, (x) => garble(garble(x, "win1252"), "win1252")],
  cp1256_as_latin1: [old, (x) => garble(x, "win1252", "win1256")],
};
const q = (s) => `'${s.replace(/\\/g, "\\\\").replace(/'/g, "''")}'`;
const out = ["SET NAMES utf8mb4;"];
for (const [name, [rows, damage]] of Object.entries(kinds)) {
  out.push(`DROP TABLE IF EXISTS ${name};`, `CREATE TABLE ${name} (id INT AUTO_INCREMENT PRIMARY KEY, name TEXT, want TEXT) DEFAULT CHARSET utf8mb4;`);
  const add = (have, want) => out.push(`INSERT INTO ${name} (name, want) VALUES (${q(have)}, ${q(want)});`);
  rows.forEach((x) => add(damage(x), x));
  good.forEach((x) => add(x, x));
  // Part good, part damaged: left alone, because no single conversion is right for it.
  for (const x of ["سليم ", "Café "]) add(x + damage("محمد"), x + damage("محمد"));
  out.push(`INSERT INTO ${name} (name, want) VALUES (NULL, NULL);`);
  const [look, repair] = sqlFor(fix(damage(rows[0])).steps, name, "name").split("-- 2\n");
  out.push(look.replace("LIMIT 50", "LIMIT 0"), repair);
  out.push(`SELECT 'WRONG', '${name}', id, name, want FROM ${name} WHERE NOT (CAST(name AS BINARY) <=> CAST(want AS BINARY));`);
  out.push(`SELECT '${name}', COUNT(*), 'rows' FROM ${name};`, `DROP TABLE ${name};`);
}
console.log(out.join("\n"));
