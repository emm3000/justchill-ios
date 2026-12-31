import CoreDomain
import Testing

struct PadPlacesTests {
    private let ordered = ["Comida", "Transporte", "Mercado", "Viajes", "Mascotas"].map { category($0) }

    @Test(
        "with three places the last one goes to the Category saved in most recently among the rest",
        arguments: [
            (["Mascotas", "Viajes"], ["Comida", "Transporte", "Mascotas"]),
            (["Comida", "Mascotas"], ["Comida", "Transporte", "Mascotas"]),
            (["Mercado", "Mascotas"], ["Comida", "Transporte", "Mercado"]),
            (["Comida"], ["Comida", "Transporte", "Mercado"]),
        ])
    func fillsTheLastPlace(savedLatestFirst: [String], places: [String]) throws {
        // Dated oldest where saved latest, so that only the save time can pick the right one.
        let uses = try savedLatestFirst.enumerated().map { position, name in
            try use(name, at: "2026-10-0\(position + 1)T12:00:00", savedAt: "2026-12-0\(9 - position)T12:00:00")
        }

        #expect(ordered.inPadPlaces(room: 3, uses: uses).map(\.name) == places)
    }

    @Test("when several were saved at the same instant, the latest dated Movement wins the last place")
    func breaksASharedSaveByDate() throws {
        let uses = [
            try use("Viajes", at: "2026-10-01T12:00:00", savedAt: "2026-12-01T12:00:00"),
            try use("Mascotas", at: "2026-10-02T12:00:00", savedAt: "2026-12-01T12:00:00"),
        ]

        #expect(ordered.inPadPlaces(room: 3, uses: uses).map(\.name) == ["Comida", "Transporte", "Mascotas"])
    }

    @Test("Categories that all fit keep their order", arguments: [5, 9])
    func keepsAllThatFit(room: Int) throws {
        let uses = [try use("Mascotas", at: "2026-10-01T12:00:00")]

        #expect(ordered.inPadPlaces(room: room, uses: uses) == ordered)
    }

    @Test("with no room nothing gets a place")
    func givesNoPlaceWithoutRoom() {
        #expect(ordered.inPadPlaces(room: 0, uses: []).isEmpty)
    }
}
