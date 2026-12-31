import CoreDomain
import Testing

@testable import FeatureSettings

struct AccountTypeChoiceTests {
    @Test("the choice of a type offers every one")
    func offersEveryType() {
        #expect(Set(AccountType.inOrderOfChoice) == Set(AccountType.allCases))
    }
}
