import Foundation

/// Letters stored as finished shapes, which is how many PDF files and old programs keep Arabic, and lines stored from left to right.
enum Shapes {
    typealias Scalars = [Unicode.Scalar]
    private enum Form { case alone, last, first, middle }

    /// Where a shape stands in its word, from the order of the block FE80..FEFC.
    private static let forms: [UInt32: Form] = {
        let sizes = [1, 2, 2, 2, 2, 4, 2, 4, 2, 4, 4, 4, 4, 4, 2, 2, 2, 2, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 2, 2, 4]
        var out: [UInt32: Form] = [:], at: UInt32 = 0xFE80
        for n in sizes { for form in [Form.alone, .last, .first, .middle].prefix(n) { out[at] = form; at += 1 } }
        while at <= 0xFEFC { out[at] = .alone; out[at + 1] = .last; at += 2 }
        return out
    }()

    /// True when the shapes run backwards: words that begin with a last shape and end with a first one.
    static func areBackwards(_ text: Scalars) -> Bool {
        var yes = 0, no = 0
        for word in runs(text, where: { 0xFE80...0xFEFC ~= $0.value || 0x64B...0x652 ~= $0.value }) where word.matches {
            let f = word.text.compactMap { forms[$0.value] }
            for (a, b) in zip(f, f.dropFirst()) {
                if (a == .first || a == .middle) && (b == .middle || b == .last) { no += 1 }
                if (a == .last || a == .middle) && (b == .middle || b == .first) { yes += 1 }
            }
        }
        return yes > no
    }

    /// Plain letters in reverse: "ةبتكملا" for "المكتبة". No word begins with ة, and none of these ends with it.
    static func areBackwardsPlain(_ text: Scalars) -> Bool {
        let words = runs(text, where: { 0x621...0x652 ~= $0.value }).filter { $0.matches && $0.text.count > 2 }.map(\.text)
        let right = words.filter { w in
            w.last == "ة" || (w[0] == "ا" && w[1] == "ل") || (w.count > 2 && "وفبك".unicodeScalars.contains(w[0]) && w[1] == "ا" && w[2] == "ل")
        }.count
        let wrong = words.filter { $0[0] == "ة" || ($0[$0.count - 2] == "ل" && $0[$0.count - 1] == "ا") }.count
        return words.contains { $0[0] == "ة" } && wrong > right * 2
    }

    /// Lines written from left to right as they look, put back in reading order. Numbers and Latin words keep theirs.
    static func turnLines(_ text: Scalars) -> Scalars {
        Scalars(text.split(separator: "\n", omittingEmptySubsequences: false).map { turn(Scalars($0)) }.joined(separator: ["\n"]))
    }

    private static let mirror: [Unicode.Scalar: Unicode.Scalar] = ["(": ")", ")": "(", "[": "]", "]": "[", "«": "»", "»": "«", "<": ">", ">": "<"]

    private static func turn(_ line: Scalars) -> Scalars {
        var s = Scalars(line.reversed().map { mirror[$0] ?? $0 })
        func plain(_ c: Unicode.Scalar) -> Bool { isLatin(c) || 0x30...0x39 ~= c.value || 0x660...0x669 ~= c.value || 0x6F0...0x6F9 ~= c.value }
        var i = 0
        while i < s.count {
            guard plain(s[i]) else { i += 1; continue }
            var end = i + 1
            while end < s.count, plain(s[end]) || ".,:/%@_+-".unicodeScalars.contains(s[end]) { end += 1 }
            while !plain(s[end - 1]) { end -= 1 }
            s[i..<end].reverse()
            i = end
        }
        return s
    }

    /// Shapes to letters. A phrase kept as one sign (ﷺ, ﷻ, ﷽) is typed on purpose and stays; ﷲ among shapes is just a word of the line.
    static func letters(_ s: Scalars) -> Scalars {
        s.flatMap { c -> Scalars in
            if c.value == 0xFDF2 { return ["ا", "ل", "ل", "ه"] }
            return isShape(c) ? Scalars(String(c).precomposedStringWithCompatibilityMapping.unicodeScalars) : [c]
        }
    }
}
