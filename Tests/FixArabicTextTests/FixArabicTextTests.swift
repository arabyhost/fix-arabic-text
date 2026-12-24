import Foundation
import XCTest
import FixArabicText

final class FixArabicTextTests: XCTestCase {
    /// cases.json holds what the JavaScript version answers. Both have to agree on the text and on what had happened to it.
    func testSameAsJavaScript() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "cases", withExtension: "json"))
        let cases = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [[String: Any]])
        XCTAssertGreaterThan(cases.count, 400)
        for c in cases {
            let from = try XCTUnwrap(c["in"] as? String)
            let r = FixArabicText.fix(from)
            XCTAssertEqual(r.text, c["out"] as? String, from)
            XCTAssertEqual(r.steps.map(name), c["steps"] as? [String], from)
            XCTAssertEqual(r.guessed, (c["guessed"] as? NSNumber)?.intValue, from)
            XCTAssertEqual(r.lost, (c["lost"] as? NSNumber)?.intValue, from)
        }
    }

    private func name(_ step: FixArabicText.Step) -> String {
        switch step {
        case .utf8(let table): return "utf8 \(table.rawValue)"
        case .oneByte(let from, let table): return "\(from.rawValue) \(table.rawValue)"
        default: return "\(step)"
        }
    }

    func testThereAndBack() {
        let text = "الشركة المتحدة للتجارة، القاهرة (مصر)"
        for table in FixArabicText.Table.allCases where table != .iso6 {
            XCTAssertEqual(FixArabicText.fix(FixArabicText.garble(text, as: table)).text, text, table.rawValue)
        }
        XCTAssertEqual(FixArabicText.fix(FixArabicText.garble(text, as: .win1252, from: .win1256)).text, text)
        XCTAssertEqual(FixArabicText.garble("سلام", as: .win1252, from: .win1256), "ÓáÇã")
    }

    func testFiles() {
        XCTAssertEqual(FixArabicText.decode(Data([0xC7, 0xE1, 0xD3, 0xE1, 0xC7, 0xE3])), "السلام")
        XCTAssertEqual(FixArabicText.decode(Data([0xEF, 0xBB, 0xBF] + Array("السلام".utf8))), "السلام")
        XCTAssertEqual(FixArabicText.decode(Data([0xFF, 0xFE, 0x33, 0x06])), "س")
        XCTAssertEqual(FixArabicText.decode(Data([0xFE, 0xFF, 0x06, 0x33])), "س")
        XCTAssertEqual(FixArabicText.decode(Data()), "")
    }

    func testLongText() {
        let text = String(repeating: "سارة,القاهرة,250\nplain,row,1\nCafé,Paris,2\n", count: 500)
        XCTAssertEqual(FixArabicText.fix(FixArabicText.garble(text, as: .win1252)).text, text)
    }
}
