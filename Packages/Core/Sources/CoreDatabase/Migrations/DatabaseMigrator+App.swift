import GRDB

extension DatabaseMigrator {
    static let v1 = "v1-create-ledger-with-defaults"

    static var app: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration(v1) { db in
            try db.createV1Tables()
            try db.seedV1Defaults()
        }
        return migrator
    }
}
