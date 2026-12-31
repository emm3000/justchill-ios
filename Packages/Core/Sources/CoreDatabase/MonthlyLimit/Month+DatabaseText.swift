import CoreDomain
import Foundation

extension Month {
    private static let databaseTextFormat = "%04d-%02d"
    private static let databaseTextSeparator: Character = "-"
    private static let databaseTextComponentCount = 2

    init(databaseText: String) throws(DomainError) {
        let components = databaseText.split(separator: Month.databaseTextSeparator).compactMap { Int($0) }
        guard components.count == Month.databaseTextComponentCount else { throw DomainError.storageFailure }
        try self.init(year: components[0], month: components[1])
    }

    // The queries compare Months as text, so the order of the text has to be the one of the calendar.
    var databaseText: String {
        String(format: Month.databaseTextFormat, year, number)
    }
}
