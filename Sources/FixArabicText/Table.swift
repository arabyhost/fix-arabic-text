// The tables are written by test/swift-cases.mjs from src/index.ts.

extension FixArabicText {
    /// A one-byte table that text is saved with, or read with by mistake.
    public enum Table: String, CaseIterable, Sendable {
        /// Windows-1252, Western Europe
        case win1252
        /// Windows-1256, Arabic
        case win1256
        /// Mac Roman
        case mac
        /// CP437, the DOS window of an English Windows
        case dos437
        /// CP850, Western Europe
        case dos850
        /// CP720, Arabic
        case dos720
        /// ISO-8859-6, Arabic
        case iso6

        /// Bytes 80 to FF. \0 is an unused byte.
        private var upper: String {
            switch self {
            case .win1252: return "€\u{81}‚ƒ„…†‡ˆ‰Š‹Œ\u{8D}Ž\u{8F}\u{90}‘’“”•–—˜™š›œ\u{9D}žŸ\u{A0}¡¢£¤¥¦§¨©ª«¬\u{AD}®¯°±²³´µ¶·¸¹º»¼½¾¿ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖ×ØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõö÷øùúûüýþÿ"
            case .win1256: return "€\u{67E}‚ƒ„…†‡ˆ‰\u{679}‹Œ\u{686}\u{698}\u{688}\u{6AF}‘’“”•–—\u{6A9}™\u{691}›œ\u{200C}\u{200D}\u{6BA}\u{A0}\u{60C}¢£¤¥¦§¨©\u{6BE}«¬\u{AD}®¯°±²³´µ¶·¸¹\u{61B}»¼½¾\u{61F}\u{6C1}\u{621}\u{622}\u{623}\u{624}\u{625}\u{626}\u{627}\u{628}\u{629}\u{62A}\u{62B}\u{62C}\u{62D}\u{62E}\u{62F}\u{630}\u{631}\u{632}\u{633}\u{634}\u{635}\u{636}×\u{637}\u{638}\u{639}\u{63A}\u{640}\u{641}\u{642}\u{643}à\u{644}â\u{645}\u{646}\u{647}\u{648}çèéêë\u{649}\u{64A}îï\u{64B}\u{64C}\u{64D}\u{64E}ô\u{64F}\u{650}÷\u{651}ù\u{652}ûü\u{200E}\u{200F}\u{6D2}"
            case .mac: return "ÄÅÇÉÑÖÜáàâäãåçéèêëíìîïñóòôöõúùûü†°¢£§•¶ß®©™´¨≠ÆØ∞±≤≥¥µ∂∑∏π∫ªºΩæø¿¡¬√ƒ≈∆«»…\u{A0}ÀÃÕŒœ–—“”‘’÷◊ÿŸ⁄€‹›ﬁﬂ‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔ\u{F8FF}ÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇ"
            case .dos437: return "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■\u{A0}"
            case .dos850: return "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜø£Ø×ƒáíóúñÑªº¿®¬½¼¡«»░▒▓│┤ÁÂÀ©╣║╗╝¢¥┐└┴┬├─┼ãÃ╚╔╩╦╠═╬¤ðÐÊËÈıÍÎÏ┘┌█▄¦Ì▀ÓßÔÒõÕµþÞÚÛÙýÝ¯´\u{AD}±‗¾¶§÷¸°¨·¹³²■\u{A0}"
            case .dos720: return "\u{80}\u{81}éâ\u{84}à\u{86}çêëèïî\u{8D}\u{8E}\u{8F}\u{90}\u{651}\u{652}ô¤\u{640}ûù\u{621}\u{622}\u{623}\u{624}£\u{625}\u{626}\u{627}\u{628}\u{629}\u{62A}\u{62B}\u{62C}\u{62D}\u{62E}\u{62F}\u{630}\u{631}\u{632}\u{633}\u{634}\u{635}«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀\u{636}\u{637}\u{638}\u{639}\u{63A}\u{641}µ\u{642}\u{643}\u{644}\u{645}\u{646}\u{647}\u{648}\u{649}\u{64A}≡\u{64B}\u{64C}\u{64D}\u{64E}\u{64F}\u{650}≈°∙·√ⁿ²■\u{A0}"
            case .iso6: return "\u{80}\u{81}\u{82}\u{83}\u{84}\u{85}\u{86}\u{87}\u{88}\u{89}\u{8A}\u{8B}\u{8C}\u{8D}\u{8E}\u{8F}\u{90}\u{91}\u{92}\u{93}\u{94}\u{95}\u{96}\u{97}\u{98}\u{99}\u{9A}\u{9B}\u{9C}\u{9D}\u{9E}\u{9F}\u{A0}\u{0}\u{0}\u{0}¤\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{60C}\u{AD}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{61B}\u{0}\u{0}\u{0}\u{61F}\u{0}\u{621}\u{622}\u{623}\u{624}\u{625}\u{626}\u{627}\u{628}\u{629}\u{62A}\u{62B}\u{62C}\u{62D}\u{62E}\u{62F}\u{630}\u{631}\u{632}\u{633}\u{634}\u{635}\u{636}\u{637}\u{638}\u{639}\u{63A}\u{0}\u{0}\u{0}\u{0}\u{0}\u{640}\u{641}\u{642}\u{643}\u{644}\u{645}\u{646}\u{647}\u{648}\u{649}\u{64A}\u{64B}\u{64C}\u{64D}\u{64E}\u{64F}\u{650}\u{651}\u{652}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}\u{0}"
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
