import Foundation

/// Letters written out in plain signs: HTML, JSON, links and the source of e-mails.
enum Written {
    static func read(_ text: String) -> (text: String, step: FixArabicText.Step)? {
        if has(text, "&#(?:x0?6|1[5-7][0-9][0-9])") {
            return (replace(text, "&(?:#([0-9]{2,7})|#[xX]([0-9a-fA-F]{2,6})|([A-Za-z0-9_]{2,6}));", cased: true) { g in
                if let d = g[1] { return UInt32(d).flatMap(sign) }
                if let h = g[2] { return UInt32(h, radix: 16).flatMap(sign) }
                return g[3].flatMap { named[$0] }
            }, .entities)
        }
        if has(text, #"(?:\\+u|%u)0?6[0-9a-f]{2}|(?:\\+u|%u)f[bde][0-9a-f]{2}"#) {
            var made = replaceUnits(text, #"(?:\\+u|%u)\{?([0-9a-fA-F]{4})\}?"#, cased: true) { $0[1].flatMap { UInt16($0, radix: 16) }.map { [$0] } }
            made = replace(made, #"\\+([/"])"#, cased: true) { $0[1] }
            return (replace(made, #"\\r?n"#, cased: true) { _ in "\n" }, .escapes)
        }
        if has(text, #"=\?[A-Za-z0-9_-]+\?[bq]\?"#) {
            let whole = replace(text, #"\?=\s+=\?"#, cased: true) { _ in "?==?" }
            let made = replace(whole, #"=\?([A-Za-z0-9_-]+)\?([bq])\?([^?]*)\?="#, cased: false) { header($0[1]!, $0[2]!, $0[3]!) }
            if made != text { return (made, .header) }
        }
        if has(text, "%d[89]%[89ab]"), let made = bytes(text, "%") { return (made, .percent) }
        if has(text, #"=d[89]=(?:\r?\n=)?[89ab]"#), let made = bytes(replace(text, #"=\r?\n"#, cased: true) { _ in "" }, "=") { return (made, .quoted) }
        return nil
    }

    private static let named = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{A0}", "laquo": "«", "raquo": "»", "zwnj": "\u{200C}",
                                "zwj": "\u{200D}", "rlm": "\u{200F}", "lrm": "\u{200E}", "hellip": "…", "ndash": "–", "mdash": "—"]

    private static func sign(_ n: UInt32) -> String? { n > 0 ? Unicode.Scalar(n).map { String($0) } : nil }

    /// Runs of %D8%B3 or =D8=B3, when at least one of them holds Arabic.
    private static func bytes(_ text: String, _ mark: String) -> String? {
        var done = false
        let made = replace(text, "(?:\(mark)[0-9a-fA-F]{2})+", cased: true) { g in
            guard let s = utf8Text(g[0]!.dropFirst().components(separatedBy: mark).compactMap { UInt8($0, radix: 16) }) else { return nil }
            if s.unicodeScalars.contains(where: isArabic) { done = true }
            return s
        }
        return done ? made : nil
    }

    private static func header(_ set: String, _ way: String, _ body: String) -> String? {
        var bytes: [UInt8]
        if way.lowercased() == "b" {
            var b = body.filter { !$0.isWhitespace }
            while b.last == "=" { b.removeLast() }
            guard b.count % 4 != 1, let data = Data(base64Encoded: b + String(repeating: "=", count: (4 - b.count % 4) % 4)) else { return nil }
            bytes = [UInt8](data)
        } else {
            let body = Array(body.utf8)
            bytes = []
            var i = 0
            while i < body.count {
                if body[i] == 61, i + 2 < body.count, let b = UInt8(String(decoding: body[(i + 1)...(i + 2)], as: UTF8.self), radix: 16) { bytes.append(b); i += 3; continue }
                bytes.append(body[i] == 95 ? 32 : body[i])
                i += 1
            }
        }
        return set.lowercased() == "windows-1256" ? FixArabicText.Table.win1256.text(bytes) : utf8Text(bytes)
    }

    // MARK: Patterns

    private static func pattern(_ p: String, _ cased: Bool) -> NSRegularExpression {
        // The patterns are all written in this file, and the tests run every one of them.
        try! NSRegularExpression(pattern: p, options: cased ? [] : [.caseInsensitive])
    }

    private static func has(_ text: String, _ p: String) -> Bool {
        pattern(p, false).firstMatch(in: text, range: NSRange(location: 0, length: text.utf16.count)) != nil
    }

    /// Nil from `with` leaves that match as it is.
    private static func replace(_ text: String, _ p: String, cased: Bool, _ with: ([String?]) -> String?) -> String {
        replaceUnits(text, p, cased: cased) { with($0).map { Array($0.utf16) } }
    }

    private static func replaceUnits(_ text: String, _ p: String, cased: Bool, _ with: ([String?]) -> [UInt16]?) -> String {
        let units = Array(text.utf16)
        var out: [UInt16] = [], at = 0
        for m in pattern(p, cased).matches(in: text, range: NSRange(location: 0, length: units.count)) {
            let groups = (0..<m.numberOfRanges).map { i -> String? in
                let r = m.range(at: i)
                return r.location == NSNotFound ? nil : String(decoding: units[r.location..<(r.location + r.length)], as: UTF16.self)
            }
            let end = m.range.location + m.range.length
            out += units[at..<m.range.location]
            out += with(groups) ?? Array(units[m.range.location..<end])
            at = end
        }
        return String(decoding: out + units[at...], as: UTF16.self)
    }
}
