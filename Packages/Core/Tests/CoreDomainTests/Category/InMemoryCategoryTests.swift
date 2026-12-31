import CoreDomain
import CoreTesting
import Foundation
import Testing

/// The fake the models are tested with refuses as the database does.
struct InMemoryCategoryTests {
    @Test("an add under a taken name is refused and stores nothing")
    func refusesATakenName() async {
        let food = category("Comida")
        let repository = InMemoryCategoryRepository(categories: [food], clock: FixedClock(now: .distantPast))

        await #expect(throws: DomainError.categoryNameTaken) {
            try await repository.add(CategoryDraft(name: "comida", iconID: "food", colorID: "red", type: .spend))
        }
        #expect(repository.stored == [food])
    }
}
