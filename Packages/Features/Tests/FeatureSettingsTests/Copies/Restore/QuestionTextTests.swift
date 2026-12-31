import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The two sides and what was left out, in `docs/product/copies.md`, "The question".
@Suite(.timeLimit(.minutes(1)))
struct QuestionTextTests {
    @Test("the two sides of the worked example")
    func phoneInUse() async throws {
        let model = await (try CopiesFixture(phone: try CopiesFixture.phoneInUse().ledger)).ask()

        #expect(
            model.sides.map(\.spokenText) == [
                "La copia, 15 dic, 21:40, 5 movimientos, 2 deudas", "Este teléfono, Ahora, 6 movimientos, 2 deudas",
            ])
    }

    @Test("a new phone, and a row left out of the file")
    func newPhone() async throws {
        let fixture = try CopiesFixture()
        var landing = try EditableLedger.example()
        landing.removeMovements("mov-3")
        fixture.files.answerReads(with: .success(try CopiesFixture.reading(of: landing.ledger, leftOutCount: 1)))

        let model = await fixture.ask()

        #expect(
            model.sides.map(\.spokenText) == [
                "La copia, 15 dic, 21:40, 4 movimientos, 2 deudas", "Este teléfono, Ahora, 0 movimientos, 0 deudas",
            ])
        #expect(model.question?.leftOutText == "No pudimos leer 1 cosa de esta copia. No vas a traerla.")
        #expect(
            await model.replace()?.text == "Volvió tu copia del 15 de diciembre, con 4 movimientos y 2 deudas")
    }

    @Test("with no Loan on either side that figure is not shown")
    func noLoans() async throws {
        var phone = try EditableLedger.example()
        phone.removeMovements("mov-1", "mov-2", "mov-3", "mov-4")
        phone.loans = []
        phone.payments = []
        let fixture = try CopiesFixture(phone: phone.ledger)
        fixture.files.answerReads(with: .success(try CopiesFixture.reading(of: phone.ledger)))

        let model = await fixture.ask()

        #expect(model.sides.map(\.figures) == [[.movements(1)], [.movements(1)]])
    }

    @Test("one of a thing is in the singular, and thousands have a comma")
    func figures() {
        #expect(CountText.movements(1).text == "1 movimiento")
        #expect(CountText.movements(1_399).text == "1,399 movimientos")
        #expect(CountText.loans(1).text == "1 deuda")
        #expect(CountText.loans(0).text == "0 deudas")
    }

    @Test(
        "what was left out is counted only when there is any",
        arguments: [(0, nil), (3, "No pudimos leer 3 cosas de esta copia. No vas a traerlas.")] as [(Int, String?)])
    func leftOut(count: Int, text: String?) throws {
        let copy = try CopiesFixture.reading(of: .seeded, leftOutCount: count)

        #expect(RestoreQuestion(bringing: copy, over: .seeded).leftOutText == text)
    }

    @Test(
        "the moment has no zero before the hour, and the year only when it is another",
        arguments: [
            (2026, 21, 40, "15 dic, 21:40"), (2026, 9, 5, "15 dic, 9:05"), (2025, 21, 40, "15 dic 2025, 21:40"),
        ])
    func moment(year: Int, hour: Int, minute: Int, text: String) throws {
        let moment = try OccurredAt(year: year, month: 12, day: 15, hour: hour, minute: minute, second: 59)

        #expect(MomentText(moment, today: try Day(year: 2026, month: 12, day: 28)).text == text)
    }

    @Test(
        "what came back names no figure of zero, and the year only when it is another",
        arguments: [
            (2025, 5, 2, "Volvió tu copia del 15 de diciembre de 2025, con 5 movimientos y 2 deudas"),
            (2026, 1, 1, "Volvió tu copia del 15 de diciembre, con 1 movimiento y 1 deuda"),
            (2026, 1_399, 0, "Volvió tu copia del 15 de diciembre, con 1,399 movimientos"),
            (2026, 0, 2, "Volvió tu copia del 15 de diciembre, con 2 deudas"),
            (2026, 0, 0, "Volvió tu copia del 15 de diciembre"),
        ])
    func cameBack(year: Int, movements: Int, loans: Int, text: String) throws {
        let restored = RestoredCopy(
            madeOn: try Day(year: year, month: 12, day: 15),
            landed: LedgerCounts(
                accounts: 1, categories: 1, movements: movements, loans: loans, payments: 9, monthlyLimits: 9),
            today: try Day(year: 2026, month: 12, day: 28))

        #expect(restored.text == text)
    }

    @Test(
        "each refusal has its title and says what to do",
        arguments: [
            (
                .cannotBeOpened, "No pudimos leer ese archivo",
                "Si está en la nube, revisa tu internet y vuelve a elegirlo."
            ),
            (.tooLarge, "Ese archivo es demasiado grande", "Este teléfono no puede abrirlo."),
            (.empty, "Ese archivo está vacío", "Busca uno que empiece con «justchill-backup»."),
            (
                .notSnapshot, "Ese archivo no es una copia de JustChill",
                "Busca uno que empiece con «justchill-backup»."
            ),
            (.damaged, "Esa copia está dañada", "Prueba con otra que hayas guardado."),
            (
                .fromNewerApp, "Esa copia es de una versión más nueva",
                "Actualiza JustChill y vuelve a traerla."
            ),
            (
                .fromOlderApp, "Esa copia es de una versión anterior",
                "Actualiza JustChill en el teléfono donde la guardaste, guarda otra copia y tráela."
            ),
        ] as [(SnapshotRefusal, String, String)])
    func refusals(refusal: SnapshotRefusal, title: String, advice: String) {
        #expect(refusal.title == title)
        #expect(refusal.text == "\(advice) Lo que tienes en este teléfono no cambió.")
    }
}
