// Writes Sources/FixArabicText/Table.swift from the tables of index.js, and what fix() answers as the Swift tests' expected results.
// Run: node test/swift-cases.mjs
import { readFileSync, writeFileSync } from "node:fs";
import { fix, garble } from "../index.js";
const root = new URL("../", import.meta.url);
const source = readFileSync(new URL("src/index.ts", root), "utf8");
const tables = new Function("return " + /const TABLES = (\{[\s\S]*?\n\}) as const;/.exec(source)[1])();
const about = { win1252: "Windows-1252, Western Europe", win1256: "Windows-1256, Arabic", mac: "Mac Roman", dos437: "CP437, the DOS window of an English Windows", dos850: "CP850, Western Europe", dos720: "CP720, Arabic", iso6: "ISO-8859-6, Arabic" };
const swift = (s) => [...s].map((c) => (/[\p{L}\p{N}\p{S}\p{P}]/u.test(c) && !/[\u0600-\u06FF\uF8FF"\\]/.test(c) ? c : `\\u{${c.codePointAt(0).toString(16).toUpperCase()}}`)).join("");
writeFileSync(new URL("Sources/FixArabicText/Table.swift", root), `// The tables are written by test/swift-cases.mjs from src/index.ts.

extension FixArabicText {
    /// A one-byte table that text is saved with, or read with by mistake.
    public enum Table: String, CaseIterable, Sendable {
${Object.keys(tables).map((k) => `        /// ${about[k]}\n        case ${k}`).join("\n")}

        /// Bytes 80 to FF. \\0 is an unused byte.
        private var upper: String {
            switch self {
${Object.entries(tables).map(([k, v]) => `            case .${k}: return "${swift(v)}"`).join("\n")}
            }
        }

        private static let signs: [Table: [Unicode.Scalar]] = Dictionary(uniqueKeysWithValues: allCases.map { ($0, Array($0.upper.unicodeScalars)) })
        private static let bytes: [Table: [Unicode.Scalar: UInt8]] = signs.mapValues { signs in
            Dictionary(uniqueKeysWithValues: signs.enumerated().filter { $1.value > 0 }.map { ($1, UInt8($0 + 128)) })
        }

        /// The byte 80 or above that a sign stands for.
        func byte(_ sign: Unicode.Scalar) -> UInt8? { Table.bytes[self]![sign] }

        /// The sign of a byte 80 or above. Nil for an unused one.
        func sign(_ byte: UInt8) -> Unicode.Scalar? {
            let sign = Table.signs[self]![Int(byte) - 128]
            return sign.value > 0 ? sign : nil
        }

        /// Bytes read with this table.
        func text(_ bytes: [UInt8]) -> String {
            let signs = Table.signs[self]!
            return string(bytes.map { $0 < 128 ? Unicode.Scalar($0) : signs[Int($0) - 128] })
        }

        private static let known = Set(signs.values.joined().filter { $0.value > 0x7F })

        /// What a repaired sign may be: Arabic, its marks and shapes, emoji, or a sign from the tables themselves (damaged twice).
        static func isExpected(_ c: Unicode.Scalar) -> Bool {
            switch c.value {
            case 0x60C...0x60F, 0x61B...0x6FF, 0x2000...0x206F, 0x20A0...0x20CF, 0x2190...0x22FF, 0x2500...0x25FF, 0x2600...0x27BF,
                 0xFB50...0xFDFF, 0xFE0F, 0xFE70...0xFEFF, 0xFFFD, 0x1F000...0x1FAFF: return true
            default: return known.contains(c)
            }
        }
    }
}
`);

const good = ["السلام عليكم", "أحمد على 010 فاتورة رقم ٢٥ — شكرًا", "الشركة المتحدة للتجارة، القاهرة (مصر)", "مرحبًا بك في متجرنا! السعر 250 ج.م", "فقط، ثم حفظ الملف؟", "صفحة", "محمد", "تم الدفع: 1,250.50 EGP order #4512",
  "اسم العميل;المدينة\nسارة;الإسكندرية\nخالد;طنطا", "Hello أهلا world", "گلستان پدر چای", "پژوهش‌های گفتمان چاپ شد", "یہ ایک کتاب ہے", "هەولێر پایتەختی هەرێمی کوردستانە", "قال ﷺ شكرا 👍", "حرف", "حفظ وصف 25%", "“مرحبا” – €5"];
const cases = new Set([...good, "", "123", "Café résumé à Paris", "El niño está aquí", "naïve façade déjà vu", "€ 25 – “quote”", "Привет мир", "שלום", "日本語", "المقاس ط، واللون ظ؟", "قطر؟ خط، حظ© فقط«", "© ArabyHost™ 2026 ®", "كتاب ﷲ ﷻ", "﷽",
  "ÙØ§ØªÙˆØ±Ø©", "Ø£Ø­Ù…Ø¯", "Ø£Ø­Ù…Ø¯".replace("\u00ad", ""), "ÇáÓáÇã Úáíßã æ ÑÍãÉ Çááå", "ﻣﺤﻤﺪ", "ﺪﻤﺤﻣ", "=D8=A3=D8=AD=D9=85=D8=AF", "=D8=A3=D8=\r\n=AD=\nx", "ﻢﻜﻴﻠﻋ ﻡﻼﺴﻟﺍ", "Ø¹", "ةبتكملا ىلإ بهذ", "(ةرهاقلا) 2026 ةنس يف رصم",
  "ةعماجلا a-b.com يف 12:30\nةسردملا", "Ø§Ù„Ø³Ø¹Ø± 5Ø¬", "سليم جدا Ø£Ø­Ù…Ø¯", "ﻪﯿﻠﻋ ﷲ ﻰﻠﺻ", "۱۴۰۲ لﺎﺳ شراﺰﮔ", "????", "محم\uFFFDد", "\\u0645\\u0631\\u062d\\u0628\\u0627 \\ud83d\\udc4d \\/ \\n", "%u0645%u0631%u062D", "&#1605;&#1585; &amp; &nbsp;&bogus; &#x645;", "https://x.com/?q=%D9%85%D8%B1%D8%AD&b=%41%FF",
  "=?UTF-8?Q?=D9=85=D8=B1_a?= =?utf-8?b?" + Buffer.from("حبا").toString("base64").replace(/=+$/, "") + "?=", "=?windows-1256?B?" + Buffer.from([0xe3, 0xd1, 0xcd, 0xc8, 0xc7]).toString("base64") + "?=", "=?utf-8?b?!!!?="]);
for (const t of good) {
  for (const as of ["win1252", "win1256", "mac", "dos437", "dos850", "dos720"]) { const g = garble(t, as); cases.add(g); cases.add(garble(g, "win1252")); cases.add("نص " + g); }
  for (const from of ["win1256", "iso6"]) for (const as of ["win1252", "mac"]) cases.add(garble(t, as, from));
  cases.add(encodeURIComponent(t)); cases.add([...t].map((c) => (c > "\x7f" ? `&#${c.codePointAt(0)};` : c)).join(""));
}
const name = (s) => (s.kind === "utf8" ? `utf8 ${s.as}` : s.as ? `${s.kind} ${s.as}` : s.kind);
const rows = [...cases].map((t) => { const r = fix(t); return JSON.stringify({ in: t, out: r.text, steps: r.steps.map(name), guessed: r.guessed, lost: r.lost }); });
writeFileSync(new URL("Tests/FixArabicTextTests/cases.json", root), `[\n${rows.join(",\n")}\n]\n`);
console.log(`${Object.keys(tables).length} tables, ${rows.length} cases`);
