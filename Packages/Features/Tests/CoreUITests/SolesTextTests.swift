import CoreDomain
import CoreUI
import Testing

struct SolesTextTests {
    @Test("a limit is written in whole soles", arguments: [(180_000, "S/\u{00A0}1,800"), (180_050, "S/\u{00A0}1,800")])
    func writesLimit(cents: Int64, expected: String) throws {
        #expect(SolesText(limit: try Amount(cents: cents)).text == expected)
    }

    @Test("under a bar there is only the number", arguments: [(0, "0"), (270, "270"), (1_158, "1,158")])
    func writesNumber(soles: Int64, expected: String) {
        #expect(SolesText(soles).number == expected)
    }
}
