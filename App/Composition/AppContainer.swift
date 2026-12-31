import CoreDatabase
import CoreDomain
import CoreSnapshot
import CoreUI
import FeatureLoan
import FeatureReport
import FeatureSettings
import FeatureTransaction
import FeatureWelcome
import Foundation

final class AppContainer {
    private static let databaseFileName = "justchill.sqlite"
    private static let unsavedMovementFileName = "unsaved-movement.json"
    private static let lastExportFileName = "last-export.json"
    private static let sharedTableDirectoryName = "shared-table"

    private let clock = SystemClock()
    private let timeZone = TimeZone.current
    private let accounts: any AccountRepository
    private let categories: any CategoryRepository
    private let limits: any MonthlyLimitRepository
    let loans: any LoanRepository
    let movements: any MovementRepository
    private let ledgerVersions: any LedgerVersionRepository
    private let reports: any MonthReportRepository
    private let snapshots: any SnapshotRepository
    let unsavedStore: UnsavedMovementStore
    /// The only ones: a copy goes on being made, and a Restore that has begun goes on, when the page is left.
    let exports: ExportModel
    let restore: RestoreModel
    /// As the App Store shows it.
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

    init() throws(DomainError) {
        let directory = try Self.makeDataDirectory()
        let database = try AppDatabase.open(at: directory.appending(path: Self.databaseFileName))
        accounts = GRDBAccountRepository(database: database, clock: clock)
        categories = GRDBCategoryRepository(database: database, clock: clock)
        limits = GRDBMonthlyLimitRepository(database: database, clock: clock, timeZone: timeZone)
        loans = GRDBLoanRepository(database: database, clock: clock, timeZone: timeZone)
        movements = GRDBMovementRepository(database: database, clock: clock)
        ledgerVersions = GRDBLedgerVersionRepository(database: database)
        reports = GRDBMonthReportRepository(database: database)
        unsavedStore = UnsavedMovementStore(file: directory.appending(path: Self.unsavedMovementFileName))
        snapshots = GRDBSnapshotRepository(database: database, clock: clock)
        let snapshotFiles = DiskSnapshotFiles(
            tableDirectory: URL.temporaryDirectory.appending(path: Self.sharedTableDirectoryName))
        exports = ExportModel(
            snapshots: snapshots,
            files: snapshotFiles,
            store: LastExportStore(file: directory.appending(path: Self.lastExportFileName)),
            appVersion: version ?? "",
            clock: clock,
            timeZone: timeZone
        )
        restore = RestoreModel(
            exports: exports, snapshots: snapshots, files: snapshotFiles, clock: clock, timeZone: timeZone)
    }

    /// For a new one.
    func makeAccountFormModel() -> AccountFormModel {
        AccountFormModel(accounts: accounts)
    }

    func makeAccountsModel() -> AccountsModel {
        AccountsModel(accounts: accounts)
    }

    func makeAmountPadModel(undone: Movement?) -> AmountPadModel {
        AmountPadModel(
            undone: undone,
            accounts: accounts,
            categories: categories,
            movements: movements,
            unsavedStore: unsavedStore,
            clock: clock,
            timeZone: timeZone
        )
    }

    func makeCategoriesModel() -> CategoriesModel {
        CategoriesModel(categories: categories)
    }

    func makeCategoryFormModel(for categoryID: CategoryID) -> CategoryFormModel {
        CategoryFormModel(for: categoryID, categories: categories)
    }

    func makeCategoryFormModel(newOf type: CategoryType) -> CategoryFormModel {
        CategoryFormModel(newOf: type, categories: categories)
    }

    func makeCategoryFormModel(for new: NewCategory) -> CategoryFormModel {
        CategoryFormModel(newOf: new.type, named: new.name, saving: new.amount, categories: categories)
    }

    func makeCategoryReportModel(of category: CoreDomain.Category?, in month: Month) -> CategoryReportModel {
        CategoryReportModel(category: category, month: month, reports: reports, clock: clock, timeZone: timeZone)
    }

    func makeDebtsModel() -> DebtsModel {
        DebtsModel(loans: loans, clock: clock, timeZone: timeZone)
    }

    func makeEditLoanModel(for loanID: LoanID) -> EditLoanModel {
        EditLoanModel(loanID: loanID, loans: loans, clock: clock, timeZone: timeZone)
    }

    func makeEditMovementModel(for movementID: MovementID) -> EditMovementModel {
        EditMovementModel(
            movementID: movementID,
            movements: movements,
            accounts: accounts,
            categories: categories,
            clock: clock,
            timeZone: timeZone
        )
    }

    func makeEditPaymentModel(for paymentID: PaymentID) -> EditPaymentModel {
        EditPaymentModel(paymentID: paymentID, loans: loans, clock: clock, timeZone: timeZone)
    }

    func makeHomeModel() -> HomeModel {
        HomeModel(
            movements: movements, limitOffer: LimitOfferStore(defaults: .standard), clock: clock, timeZone: timeZone)
    }

    func makeLimitPadModel() -> LimitPadModel {
        LimitPadModel(movements: movements, limits: limits, clock: clock, timeZone: timeZone)
    }

    func makeMessageModel() -> MessageModel {
        MessageModel(ledger: ledgerVersions, now: { ContinuousClock.now })
    }

    func makeMonthReportModel() -> MonthReportModel {
        MonthReportModel(reports: reports, clock: clock, timeZone: timeZone)
    }

    func makeSplitModel(for movementID: MovementID) -> SplitModel {
        SplitModel(
            movementID: movementID,
            movements: movements,
            loans: loans,
            accounts: accounts,
            categories: categories,
            clock: clock,
            timeZone: timeZone
        )
    }

    func makeNewLoanModel(undone: Loan?) -> NewLoanModel {
        NewLoanModel(undone: undone, loans: loans, clock: clock, timeZone: timeZone)
    }

    func makeNewPaymentModel(
        for person: Person, _ direction: LoanDirection, undone: [Payment]
    ) -> NewPaymentModel {
        NewPaymentModel(
            person: person, direction: direction, undone: undone, loans: loans, clock: clock, timeZone: timeZone)
    }

    func makePersonDebtsModel(for person: Person, _ direction: LoanDirection) -> PersonDebtsModel {
        PersonDebtsModel(person: person, direction: direction, loans: loans, clock: clock, timeZone: timeZone)
    }

    func makeSearchModel() -> SearchModel {
        SearchModel(
            movements: movements,
            categories: categories,
            clock: clock,
            timeZone: timeZone,
            pause: { try await Task.sleep(for: $0) }
        )
    }

    func makeSettingsModel() -> SettingsModel {
        SettingsModel(
            accounts: accounts, categories: categories, limits: limits, clock: clock, timeZone: timeZone)
    }

    func makeWelcomeModel() -> WelcomeModel {
        WelcomeModel(store: WelcomeStore(defaults: .standard), snapshots: snapshots)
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
