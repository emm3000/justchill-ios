import CoreDomain
import Testing

struct PersonKeyTests {
    @Test(
        "each letter with a mark is the letter without it",
        arguments: [
            ("áàâäã", "aaaaa"), ("éèêë", "eeee"), ("íìîï", "iiii"), ("óòôöõ", "ooooo"), ("úùûü", "uuuu"),
            ("ñ", "n"), ("ç", "c"),
        ])
    func foldsMarks(marked: String, plain: String) {
        #expect(PersonKey(marked).rawValue == plain)
        #expect(PersonKey(marked.uppercased()).rawValue == plain)
    }

    @Test("a mark written apart from its letter is removed", arguments: ["\u{0300}", "\u{0301}", "\u{036F}"])
    func removesCombiningMarks(mark: String) {
        #expect(PersonKey("a\(mark)na").rawValue == "ana")
    }

    @Test("no other letter changes", arguments: ["ø", "ß", "ł", "å"])
    func keepsOtherLetters(letter: String) {
        #expect(Array(PersonKey(letter).rawValue.unicodeScalars) == Array(letter.unicodeScalars))
    }

    @Test(
        "every space the document lists parts two words",
        arguments: Array(0x09...0x0D) + [0x20, 0x85, 0xA0, 0x1680] + Array(0x2000...0x200A)
            + [0x2028, 0x2029, 0x202F, 0x205F, 0x3000])
    func foldsSpaces(codePoint: Int) throws {
        let space = String(try #require(Unicode.Scalar(codePoint)))

        #expect(PersonKey("\(space)Ana\(space)\(space)Torres\(space)").rawValue == "ana torres")
    }

    @Test("a zero width space is not a space")
    func keepsZeroWidthSpace() {
        #expect(PersonKey("ana\u{200B}torres").rawValue == "ana\u{200B}torres")
    }

    @Test("ways to write one name are one Person", arguments: ["Juan Pérez", "juan perez", "  Juan   Pérez "])
    func groupsSpellings(name: String) {
        #expect(PersonKey(name).rawValue == "juan perez")
    }

    @Test("Muñoz and Munoz are one Person")
    func foldsEnye() {
        #expect(PersonKey("Muñoz") == PersonKey("Munoz"))
    }
}
