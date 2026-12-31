import CoreDomain
import CoreUI
import Testing

struct DomainErrorMessageTests {
    @Test("tells the reader, in tú, that storage failed and to try again")
    func storageFailureCopy() {
        #expect(DomainError.storageFailure.message == "No se pudo leer ni guardar en este iPhone. Inténtalo de nuevo.")
    }

    @Test("gives every failure its own message")
    func distinctMessages() {
        let failures: [DomainError] = [
            .negativeAmount(cents: -1),
            .zeroAmount,
            .occurredAfterToday,
            .alreadyNoted,
            .movementNotFound,
            .impossibleOccurredAt,
            .impossibleMonth(year: 2026, month: 13),
            .blankPersonName,
            .personIsUser,
            .interestOutOfRange,
            .totalDueBelowPaid,
            .paymentAboveRemaining,
            .changedSinceShown,
            .blankName,
            .accountNameTaken,
            .accountGone,
            .onlyAccount,
            .accountInUse(movements: 1),
            .categoryNameTaken,
            .reservedCategoryName,
            .categoryGone,
            .splitRefused(.nobodyElse),
            .storageFailure,
            .snapshotRefused(.damaged),
        ]

        let messages = Set(failures.map { $0.message })

        #expect(messages.count == failures.count)
    }
}
