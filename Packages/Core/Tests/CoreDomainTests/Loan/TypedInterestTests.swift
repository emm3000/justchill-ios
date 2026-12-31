import CoreDomain
import Testing

struct TypedInterestTests {
    @Test(
        "a percentage takes up to two decimals after a point or a comma",
        arguments: [
            ("7.5", 750), ("7,50", 750), ("7.05", 705), ("100", 10_000), ("100.00", 10_000), ("7.", 700), ("0", 0),
            ("", 0),
        ])
    func reads(typed: String, basisPoints: Int) {
        var field = TypedInterest(.none)
        field.change(to: "3")

        field.change(to: typed)

        #expect(field.text == typed)
        #expect(field.interest.basisPoints == basisPoints)
    }

    @Test("what is not a percentage is refused in silence", arguments: ["12.345", "1.2.3", "a", "-1", "1 2", "٣"])
    func refusesInSilence(typed: String) {
        var field = TypedInterest(.none)
        field.change(to: "3")

        field.change(to: typed)

        #expect(field.text == "3")
        #expect(field.interest.basisPoints == 300)
        #expect(!field.isAboveHighest)
    }

    @Test("above 100 is refused and says so", arguments: ["100.01", "101", "99999999999999999999999"])
    func refusesAboveHighest(typed: String) {
        var field = TypedInterest(.none)
        field.change(to: "10")

        field.change(to: typed)

        #expect(field.text == "10")
        #expect(field.isAboveHighest)
    }

    @Test("it says so until the next change that fits")
    func forgetsTheRefusal() {
        var field = TypedInterest(.none)
        field.change(to: "101")
        field.change(to: "a")
        #expect(field.isAboveHighest)

        field.change(to: "10")

        #expect(!field.isAboveHighest)
    }

    @Test("a pasted percentage can bring its sign and spaces", arguments: ["10%", " 10 % ", "10 %"])
    func acceptsPastedSign(pasted: String) {
        var field = TypedInterest(.none)

        field.change(to: pasted)

        #expect(field.text == "10")
        #expect(field.interest.basisPoints == 1_000)
    }

    @Test("a sign or a space typed after the number does not fit", arguments: ["10%", "10 "])
    func refusesTypedSign(typed: String) {
        var field = TypedInterest(.none)
        field.change(to: "10")

        field.change(to: typed)

        #expect(field.text == "10")
    }

    @Test("a sign or a space typed after the number leaves the refusal", arguments: ["10%", "10 "])
    func keepsTheRefusal(typed: String) {
        var field = TypedInterest(.none)
        field.change(to: "10")
        field.change(to: "101")

        field.change(to: typed)

        #expect(field.isAboveHighest)
    }

    @Test("a sign alone does not empty the field")
    func refusesSignAlone() {
        var field = TypedInterest(.none)
        field.change(to: "10")

        field.change(to: "%")

        #expect(field.text == "10")
    }

    @Test("it opens with what there was, and empty with none")
    func opensWithInterest() throws {
        #expect(TypedInterest(try #require(Interest(basisPoints: 750))).text == "7.5")
        #expect(TypedInterest(.none).text == "")
    }
}
