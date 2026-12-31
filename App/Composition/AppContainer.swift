import CoreDatabase
import CoreDomain
import FeatureTransaction
import Foundation

final class AppContainer {
    private static let databaseFileName = "justchill.sqlite"
    private static let unsavedMovementFileName = "unsaved-movement.json"

    private let clock = SystemClock()
    private let zone = TimeZone.current
    private let accounts: any AccountRepository
    private let categories: any CategoryRepository
    private let movements: any MovementRepository
    let unsavedStore: UnsavedMovementStore

    init() throws(DomainError) {
        let directory = try Self.makeDataDirectory()
        let database = try AppDatabase.open(at: directory.appending(path: Self.databaseFileName))
        accounts = GRDBAccountRepository(database: database, clock: clock)
        categories = GRDBCategoryRepository(database: database, clock: clock)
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
            timeZone: zone
        )
    }

    func makeEditMovementModel(for movementID: MovementID) -> EditMovementModel {
        EditMovementModel(
            movementID: movementID,
            movements: movements,
            accounts: accounts,
            categories: categories,
            clock: clock,
            timeZone: zone
        )
    }

    func makeHomeModel() -> HomeModel {
        HomeModel(movements: movements, clock: clock, timeZone: zone)
    }

    private static func makeDataDirectory() throws(DomainError) -> URL {
        let directory = URL.applicationSupportDirectory
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            throw DomainError.storageFailure
        }
        return directory
    }
}
