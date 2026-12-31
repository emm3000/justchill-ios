import CoreDomain
import Testing

struct PersonTests {
    @Test("the user is never a Person", arguments: ["Tú", "tu", "TÚ", " Tú "])
    func refusesTheUser(name: String) {
        #expect(throws: DomainError.personIsUser) { try Person(typed: name) }
    }

    @Test("a name that only starts like Tú is a Person", arguments: ["Tulio", "Tú Quispe"])
    func acceptsLongerNames(name: String) throws {
        #expect(try Person(typed: name).name == name)
    }

    @Test("a blank name is refused", arguments: ["", "  ", "\u{00A0}\n"])
    func refusesBlank(name: String) {
        #expect(throws: DomainError.blankPersonName) { try Person(typed: name) }
    }

    @Test("a name loses the spaces at its ends and keeps those inside")
    func trims() throws {
        #expect(try Person(typed: "\u{00A0} Juan   Pérez ").name == "Juan   Pérez")
    }

    @Test("people are found by a part of the name, with no accents", arguments: ["perez", "PÉR", "n p"])
    func matches(text: String) throws {
        let people = [try Person(typed: "Juan Pérez"), try Person(typed: "Ana Torres")]

        #expect(people.matching(text).map(\.name) == ["Juan Pérez"])
    }

    @Test("with nothing typed everybody matches", arguments: ["", " "])
    func matchesEverybody(text: String) throws {
        let people = [try Person(typed: "Juan Pérez"), try Person(typed: "Ana Torres")]

        #expect(people.matching(text) == people)
    }
}
