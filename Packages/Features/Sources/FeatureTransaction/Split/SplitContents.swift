import CoreDomain

struct SplitContents: Equatable {
    struct KnownPerson: Equatable {
        let person: Person
        let isIn: Bool
    }

    let spend: Movement
    let name: String
    let people: [SplitPerson]
    let shares: SplitShares
    let knownPeople: [KnownPerson]

    var hasChangedShare: Bool {
        people.contains { $0.changedShare != nil }
    }

    func share(of key: PersonKey) -> Share? {
        shares.others.first { $0.person.key == key }
    }
}
