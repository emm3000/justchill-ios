import CoreDomain
import CoreTesting

@testable import FeatureSettings

extension AccountsFixture {
    /// The form over the page, which has already read the Accounts.
    func openForm(for account: Account?, in repository: InMemoryAccountRepository) -> AccountFormModel {
        AccountFormModel(
            account: account,
            among: [
                CountedAccount(account: cash, movements: 141),
                CountedAccount(account: yape, movements: 214),
                CountedAccount(account: bcp, movements: 0),
            ],
            repository: repository
        )
    }
}
