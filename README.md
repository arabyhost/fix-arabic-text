# fix-arabic-text

[![test](https://github.com/arabyhost/fix-arabic-text/actions/workflows/test.yml/badge.svg)](https://github.com/arabyhost/fix-arabic-text/actions/workflows/test.yml)

Arabic text that shows as symbols, or backwards, turned into letters again. It works out what happened to the text, undoes it, and can write the SQL that repairs a MySQL or MariaDB column. JavaScript, no dependencies, runs in Node.js and in the browser.

**Try it without installing anything:** [Arabic text fixer](https://arabyhost.com/en/tools/fix-arabic-text/) · [بالعربية: إصلاح النص العربي](https://arabyhost.com/tools/fix-arabic-text/)

| What you see | What happened |
| --- | --- |
| `Ø§Ù„Ø³Ù„Ø§Ù…` | UTF-8 read as Windows-1252: a page with no charset, a latin1 database connection |
| `ط§ظ„ط³ظ„ط§ظ…` | UTF-8 read as Windows-1256: a CSV file opened in Excel on an Arabic Windows |
| `ÇáÓáÇã` | Windows-1256 read as Windows-1252: old subtitles and text files |
| `ÿßŸÑÿ≥ŸÑÿßŸÖ` | UTF-8 read as Mac Roman |
| `╪º┘ä╪│┘ä╪º┘à` | UTF-8 in a Windows command window (CP437, CP850, CP720) |
| `\u0633\u0644`, `&#1587;&#1604;`, `%D8%B3`, `=D8=B3`, `=?utf-8?B?…?=` | JSON, HTML, a link, the source of an email |
| `ﻡﻼﺴﻟﺍ` | Ready-made letter shapes in left-to-right order, as copied from many PDF files |

All of them mean السلام or a part of it. Text that was damaged two or three times over is repaired too, and good text beside the damage stays as it is. Persian, Urdu, Kurdish and Ottoman Turkish are repaired in the same way.

## Use it

```sh
npm install fix-arabic-text
```

```js
import { fix } from "fix-arabic-text";

fix("Ø§Ù„Ø³Ù„Ø§Ù… Ø¹Ù„ÙŠÙƒÙ…");
// { text: "السلام عليكم", steps: [{ kind: "utf8", as: "win1252" }], guessed: 0, lost: 0 }
```

- `steps` is what had happened, in the order it was undone. Empty means there was nothing to repair.
- `guessed` counts letters whose second byte was missing. The second byte of ف and of ح has no visible symbol, and copying often drops it.
- `lost` counts runs of `???` and `�`. Those letters were never saved, and only a backup has them.

`fixFile(text)` does the same for large files, and `decodeFile(bytes)` reads a file as UTF-8, UTF-16 or Windows-1256, whichever it is.

### Swift

For iOS, macOS and Swift on Linux. In Xcode choose File, Add Package Dependencies and paste `https://github.com/arabyhost/fix-arabic-text`, or in `Package.swift`:

```swift
.package(url: "https://github.com/arabyhost/fix-arabic-text.git", from: "1.1.0")
```

```swift
import FixArabicText

FixArabicText.fix("Ø§Ù„Ø³Ù„Ø§Ù…").text                       // السلام
let csv = FixArabicText.decode(try Data(contentsOf: url))   // UTF-8, UTF-16 or Windows-1256
```

`fix` gives the same `text`, `steps`, `guessed` and `lost` as the JavaScript version. The tests compare the two on 490 texts.

### Rust

```sh
cargo add fix-arabic-text --git https://github.com/arabyhost/fix-arabic-text
```

```rust
let fixed = fix_arabic_text::fix("Ø§Ù„Ø³Ù„Ø§Ù…");
assert_eq!(fixed.text, "السلام");
```

No dependencies, and the same tests. [More about the crate](rust/README.md).

### Command line

```sh
npx fix-arabic-text --bom orders.csv > fixed.csv      # --bom: Excel opens it as UTF-8
npx fix-arabic-text film.srt > film.utf8.srt
```

### Repair a database column

```js
import { fix, sqlFor } from "fix-arabic-text";

sqlFor(fix("Ø£Ø­Ù…Ø¯").steps, "wp_posts", "post_title");
```

This gives a `SELECT` that shows the first 50 repaired rows, and an `UPDATE` that repairs them all. A row changes only if damaging the repaired text again gives back exactly what is stored. Good rows, French ones and rows that are half good and half damaged stay as they are.

Before you run it:

1. Look at the site. If the site shows Arabic correctly and only phpMyAdmin shows symbols, the rows are fine and it's the column's character set that is wrong. [How to correct that instead](https://arabyhost.com/en/errors/mysql-1366-incorrect-string-value/).
2. Take a backup.
3. Leave out columns that hold serialized PHP data, such as `option_value` and `meta_value` in WordPress. That data breaks when its length changes.

## How well it works

We damaged 6,116 lines from the Arabic pages of our own site and repaired them:

| Damage | Lines that came back exactly |
| --- | --- |
| UTF-8 read as Windows-1252, once or twice | 6,116 of 6,116 |
| UTF-8 read as Mac Roman, CP437 or CP850 | 6,116 of 6,116 |
| UTF-8 read as Windows-1256 | 6,109 of 6,116 |
| Windows-1256 read as Windows-1252 | 6,064 of 6,073 |

The lines that didn't come back held one symbol such as ✘, or a single Arabic word in a line of code. Out of 57,029 good lines in Arabic, French and English, it changed two, and both quoted a `%d8%a7` link on purpose.

ISO-8859-6 is recognised as well, but one short word is not always enough to tell it from Windows-1256.

Every push runs the text tests on Node.js 18, 22 and 24, the Swift tests on Linux, the Rust tests on 1.70 to beta, and the SQL on MariaDB 10.6 to the latest and MySQL 8.0 to the latest.

## بالعربية

الأداة تعيد النص العربي الذي يظهر رموزًا أو معكوسًا كما كان، وتخبرك بما حدث له، وتكتب أمر SQL الذي يصلح عمودًا في قاعدة البيانات. [جرّبها في المتصفح](https://arabyhost.com/tools/fix-arabic-text/) دون تثبيت، ولا يخرج النص من جهازك.

## Licence

MIT. Made by [ArabyHost](https://arabyhost.com/en/), Arabic-first web hosting from Cairo.
