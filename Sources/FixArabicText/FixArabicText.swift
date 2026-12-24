import Foundation

/// Arabic text that shows as symbols: what happened to it, and the text it was.
///
///     FixArabicText.fix("Ø§Ù„Ø³Ù„Ø§Ù…").text   // السلام
///
/// The letters are still there in nearly every case. Their bytes were read with the wrong table, so writing the
/// symbols back to bytes with that same table and reading them with the right one gives the letters again, as many
/// times as it happened. Good text beside the damage stays as it is.
public enum FixArabicText {
    /// What happened to a piece of text.
    public enum Step: Equatable, Hashable, Sendable {
        /// UTF-8 read with a one-byte table.
        case utf8(as: Table)
        /// One-byte Arabic (`win1256` or `iso6`) read as a Western table.
        case oneByte(Table, as: Table)
        /// Written as `&#1587;`, as `\u0633`, as `%D8%B3`, as `=D8=B3` or as `=?utf-8?B?…?=`.
        case entities, escapes, percent, quoted, header
        /// Ready-made letter shapes, as copied from many PDF files.
        case shapes
        /// Stored from left to right.
        case reversed
    }

    public struct Result: Equatable, Sendable {
        public var text: String
        /// What had happened, in the order it was undone. Empty means there was nothing to repair.
        public var steps: [Step]
        /// Letters whose second byte was missing and that were put back by what fits best (ف, ح).
        public var guessed: Int
        /// What no tool can bring back: runs of `???` and the replacement character.
        public var lost: Int
    }

    /// The text as it was, with what had happened to it.
    public static func fix(_ input: String) -> Result {
        var text = input, steps: [Step] = [], guessed = 0
        for _ in 0..<6 {
            guard let next = repair(text), !next.text.utf8.elementsEqual(text.utf8) else { break }
            text = next.text
            guessed += next.guessed
            steps.append(next.step)
        }
        return Result(text: text, steps: steps, guessed: guessed, lost: lost(text))
    }

    /// A file as text: UTF-16 or UTF-8 when it is that, and the old Arabic table when it isn't. Damage inside it is left for `fix`.
    public static func decode(_ data: Data) -> String {
        let bytes = [UInt8](data)
        if bytes.starts(with: [0xFF, 0xFE]) || bytes.starts(with: [0xFE, 0xFF]) {
            let little = bytes[0] == 0xFF
            let units = stride(from: 2, to: bytes.count - 1, by: 2).map { i in
                UInt16(bytes[i + (little ? 1 : 0)]) << 8 | UInt16(bytes[i + (little ? 0 : 1)])
            }
            return String(decoding: units, as: UTF16.self)
        }
        return utf8Text(bytes) ?? Table.win1256.text(bytes)
    }

    /// The other direction, for tests: how a text looks after its bytes were read with the wrong table.
    /// - Parameter from: the table the text was saved with, or nil for UTF-8.
    public static func garble(_ text: String, as table: Table, from: Table? = nil) -> String {
        guard let from = from else { return table.text(Array(text.utf8)) }
        return table.text(text.unicodeScalars.map { $0.value < 0x80 ? UInt8($0.value) : from.byte($0) ?? 63 })
    }

    // MARK: One round

    typealias Scalars = [Unicode.Scalar]

    private static func repair(_ text: String) -> (text: String, step: Step, guessed: Int)? {
        if let plain = Written.read(text), !plain.text.utf8.elementsEqual(text.utf8) { return (plain.text, plain.step, 0) }

        let scalars = Scalars(text.unicodeScalars)
        var best: (text: String, step: Step, guessed: Int, score: Double)?
        func consider(_ text: String, _ step: Step, _ guessed: Int, _ score: Double) {
            if best == nil || score > best!.score { best = (text, step, guessed, score) }
        }
        for table in [Table.win1252, .win1256, .mac, .dos437, .dos850, .dos720] {
            guard let made = utf8(scalars, table) else { continue }
            // No letters yet can still be right: it was damaged more than once, and the next round goes on.
            let gained = made.text.contains { isArabic($0) || isShape($0) }
            consider(string(made.text), .utf8(as: table), made.guessed, Double(made.used - made.guessed + (gained ? 1 : 0)))
        }
        if best == nil {
            for table in [Table.win1252, .mac] {
                for kind in [Table.win1256, .iso6] {
                    guard let made = oneByte(scalars, kind, table) else { continue }
                    consider(string(made.text), .oneByte(kind, as: table), 0, likely(made.text) - Double(made.left * 2) + (kind == .win1256 ? 0.4 : 0))
                }
            }
        }
        if let best = best { return (best.text, best.step, best.guessed) }

        if scalars.contains(where: isShape) {
            return Shapes.areBackwards(scalars)
                ? (string(Shapes.letters(Shapes.turnLines(scalars))), .reversed, 0)
                : (string(Shapes.letters(scalars)), .shapes, 0)
        }
        return Shapes.areBackwardsPlain(scalars) ? (string(Shapes.turnLines(scalars)), .reversed, 0) : nil
    }

    /// UTF-8 read with a one-byte table. Only whole, valid sequences are put back, so good text beside the symbols
    /// stays as it is. A word has to be made of nothing else: "فقط،" is not one of them.
    private static func utf8(_ text: Scalars, _ table: Table) -> (text: Scalars, guessed: Int, used: Int)? {
        // These two tables hold Arabic letters themselves, so one letter that doesn't fit means it is real text.
        let arabicTable = table == .win1256 || table == .dos720
        var out: Scalars = [], guessed = 0, hits = 0, longest = 0
        for run in runs(text, where: { $0.value > 0x7F }) {
            guard run.matches else { out += run.text; continue }
            let bytes = run.text.map(table.byte)
            var made: Scalars = [], good = 0, used = 0, bad = 0, filled = 0, i = 0
            while i < bytes.count {
                defer { i += 1 }
                let b = bytes[i] ?? 0
                let size = b >= 0xC2 && b <= 0xDF ? 2 : b >= 0xE0 && b <= 0xEF ? 3 : b >= 0xF0 && b <= 0xF4 ? 4 : 0
                if size > 0, i + size <= bytes.count {
                    let rest = bytes[(i + 1)..<(i + size)].map { $0 ?? 0 }
                    if rest.allSatisfy({ $0 >= 0x80 && $0 <= 0xBF }) {
                        let point = rest.reduce(UInt32(b & (size == 2 ? 31 : size == 3 ? 15 : 7))) { $0 << 6 | UInt32($1 & 63) }
                        if let sign = Unicode.Scalar(point), Table.isExpected(sign) {
                            made.append(sign)
                            good += 1
                            used += size
                            i += size - 1
                            continue
                        }
                    }
                }
                // The second byte of ف (81) and of ح (AD) has no visible symbol, and is often lost when text is copied.
                if b == 0xD9 || b == 0xD8 {
                    made.append(b == 0xD9 ? "ف" : "ح")
                    filled += 1
                } else {
                    made.append(run.text[i])
                    bad += 1
                }
            }
            if good == 0 || bad * 2 > used || (arabicTable && (bad > 0 || filled > good)) { out += run.text; continue }
            hits += used
            longest = max(longest, good)
            guessed += filled
            out += made
        }
        // A lone "ط،" in good text looks like one damaged letter, and a few signs can fit by chance.
        if hits == 0 || (arabicTable && longest < 2) || hits * 2 < foreign(text) { return nil }
        return (out, guessed, hits)
    }

    /// One-byte Arabic read as a Western table: "ÇáÓáÇã".
    private static func oneByte(_ text: Scalars, _ from: Table, _ table: Table) -> (text: Scalars, left: Int)? {
        // In Arabic text with « » or » signs, the signs are the only thing that fits.
        if text.filter(isArabic).count >= foreign(text) { return nil }
        var out: Scalars = [], hits = 0, left = 0
        for run in runs(text, where: { $0.value > 0x7F }) {
            guard run.matches else { out += run.text; continue }
            let made = run.text.compactMap { table.byte($0).flatMap(from.sign) }
            if made.count < run.text.count { left += width(run.text); out += run.text; continue }
            hits += made.filter(isArabic).count
            out += made
        }
        // French and Spanish have such letters too, but always beside plain ones: "déjà", never whole words of them.
        var words = 0, whole = 0
        for run in runs(text, where: { isLatin($0) || $0.value > 0x7F }) where run.matches && width(run.text) > 1 && run.text.contains(where: { $0.value > 0x7F }) {
            words += 1
            if !run.text.contains(where: isLatin) { whole += 1 }
        }
        return hits >= 2 && whole > 0 && whole * 2 >= words ? (out, left) : nil
    }

    // MARK: Small helpers

    private static func lost(_ text: String) -> Int {
        let s = Scalars(text.unicodeScalars)
        return runs(s, where: { $0 == "\u{FFFD}" }).filter(\.matches).count + runs(s, where: { $0 == "?" }).filter { $0.matches && $0.text.count > 2 }.count
    }

    /// Signs that are neither plain nor Arabic.
    private static func foreign(_ text: Scalars) -> Int {
        width(text.filter { $0.value > 0x7F && !(0x600...0x6FF ~= $0.value) })
    }

    /// How usual the letters are in Arabic. Tells two readings of the same bytes apart.
    private static func likely(_ s: Scalars) -> Double {
        let signs = s.filter { 0x621...0x652 ~= $0.value || 0x671...0x6D3 ~= $0.value }
        let count = Double(max(signs.count, 1))
        let sum = signs.reduce(0.0) { $0 + log((common[$1] ?? (0x64B...0x652 ~= $1.value ? 1 : 0.05)) / 1000) }
        let western = Double(s.filter { 0xC0...0xFF ~= $0.value }.count)
        return (sum - 4 * western) / count + 2 * (Double(articles(s)) / count)
    }

    /// Words that begin with ال, with or without a joined و, ف, ب or ك.
    private static func articles(_ s: Scalars) -> Int {
        var found = 0, i = 0
        func end(_ at: Int) -> Int? {
            for skip in [1, 0] where at + skip + 1 < s.count && s[at + skip] == "ا" && s[at + skip + 1] == "ل" {
                if skip == 0 || "وفبك".unicodeScalars.contains(s[at]) { return at + skip + 2 }
            }
            return nil
        }
        while i < s.count {
            if i == 0, let e = end(0) { found += 1; i = e; continue }
            if !(0x621...0x64A ~= s[i].value), let e = end(i + 1) { found += 1; i = e; continue }
            i += 1
        }
        return found
    }

    private static let common: [Unicode.Scalar: Double] = [
        "ا": 150, "ل": 115, "ي": 80, "م": 65, "ن": 60, "و": 60, "ر": 50, "ت": 50, "ب": 40, "ة": 38, "ع": 35, "د": 32, "س": 30, "ف": 28, "ه": 28,
        "ك": 22, "أ": 22, "ق": 22, "ح": 20, "ج": 15, "ش": 12, "ص": 11, "ى": 11, "خ": 9, "إ": 9, "ط": 9, "ز": 7, "ض": 6, "ث": 6, "ذ": 5,
        "غ": 4, "ئ": 4, "ء": 4, "آ": 2, "ظ": 2, "ؤ": 2,
    ]
}

func string(_ s: [Unicode.Scalar]) -> String {
    var out = String.UnicodeScalarView()
    out.append(contentsOf: s)
    return String(out)
}

func isArabic(_ c: Unicode.Scalar) -> Bool { 0x621...0x64A ~= c.value || 0x671...0x6D3 ~= c.value }
func isShape(_ c: Unicode.Scalar) -> Bool { 0xFB50...0xFD3D ~= c.value || 0xFD50...0xFDC7 ~= c.value || 0xFE70...0xFEFC ~= c.value }
func isLatin(_ c: Unicode.Scalar) -> Bool { 0x41...0x5A ~= c.value || 0x61...0x7A ~= c.value }
/// UTF-16 units, the way the JavaScript version counts.
func width(_ s: [Unicode.Scalar]) -> Int { s.reduce(0) { $0 + ($1.value > 0xFFFF ? 2 : 1) } }

/// The text cut into stretches that match and stretches that don't.
func runs(_ s: [Unicode.Scalar], where test: (Unicode.Scalar) -> Bool) -> [(text: [Unicode.Scalar], matches: Bool)] {
    var out: [(text: [Unicode.Scalar], matches: Bool)] = [], start = 0
    while start < s.count {
        let matches = test(s[start])
        var end = start + 1
        while end < s.count, test(s[end]) == matches { end += 1 }
        out.append((Array(s[start..<end]), matches))
        start = end
    }
    return out
}

/// Bytes as UTF-8, or nil when they are something else. A byte order mark is left out.
func utf8Text(_ bytes: [UInt8]) -> String? {
    let body = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? Array(bytes.dropFirst(3)) : bytes
    let text = String(decoding: body, as: UTF8.self)
    return Array(text.utf8) == body ? text : nil
}
