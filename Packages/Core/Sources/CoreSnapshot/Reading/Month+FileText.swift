import CoreDomain

extension Month {
    init?(fileText: String) {
        guard
            let numbers = fileText.numbers(separatedBy: "-", lengths: [4, 2]),
            let month = try? Month(year: numbers[0], month: numbers[1])
        else { return nil }
        self = month
    }
}
