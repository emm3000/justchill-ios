import CoreDatabase
import CoreDomain
import FeatureTransaction
import Foundation

final class AppContainer {
    private static let databaseFileName: String = "justchill.sqlite"
    private static let unsavedMovementFileName = "unsaved-movement.json"

    private let clock: any WallClock = SystemClock()
    private let zone: TimeZone = TimeZone.current
    private let accounts: any AccountRepository
    private let categories: any CategoryRepository
    private let movements: any MovementRepository
    let unsavedStore: UnsavedMovementStore

    init() throws(DomainError) {
        let directory = try Self.makeDataDirectory()
        let database = try AppDatabase.open(at: directory.appending(path: Self.databaseFileName))
        accounts = GRDBAccountRepository(database: database)
        categories = GRDBCategoryRepository(database: database)
        movements = GRDBMovementRepository(database: database, clock: clock)
        unsavedStore = UnsavedMovementStore(file: directory.appending(path: Self.unsavedMovementFileName))
    }

    func makeAmountPadModel() -> AmountPadModel {
        AmountPadModel(
            accounts: accounts,
            categories: categories,
            movements: movements,
            unsavedStore: unsavedStore,
            clock: clock,
            zone: zone
        )
    }

    func makeMonthModel() -> MonthModel {
        MonthModel(movements: movements, clock: clock, zone: zone)
    }

    private static func makeDataDirectory() throws(DomainError) -> URL {
        let directory: URL = URL.applicationSupportDirectory
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            throw DomainError.storageFailure
        }
        return directory
    }
}
