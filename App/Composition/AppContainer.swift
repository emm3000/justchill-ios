import CoreDatabase
import CoreDomain
import FeatureTransaction
import Foundation

final class AppContainer {
    private static let databaseFileName: String = "justchill.sqlite"

    private let clock: any WallClock = SystemClock()
    private let zone: TimeZone = TimeZone.current
    private let accounts: any AccountRepository
    private let categories: any CategoryRepository
    private let movements: any MovementRepository

    init() throws(DomainError) {
        let database: AppDatabase = try AppDatabase.open(at: Self.makeDatabaseURL())
        accounts = GRDBAccountRepository(database: database)
        categories = GRDBCategoryRepository(database: database)
        movements = GRDBMovementRepository(database: database, clock: clock)
    }

    func makeAmountPadModel() -> AmountPadModel {
        AmountPadModel(
            accounts: accounts,
            categories: categories,
            movements: movements,
            clock: clock,
            zone: zone
        )
    }

    func makeMonthModel() -> MonthModel {
        MonthModel(movements: movements, clock: clock, zone: zone)
    }

    private static func makeDatabaseURL() throws(DomainError) -> URL {
        let directory: URL = URL.applicationSupportDirectory
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            throw DomainError.storageFailure
        }
        return directory.appending(path: databaseFileName)
    }
}
