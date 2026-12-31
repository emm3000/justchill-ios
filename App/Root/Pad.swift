import CoreDomain

/// What can be typed over any tab. `undone` is what had been saved, on the pad that "Deshacer" brings back.
enum Pad: Hashable, Identifiable {
    /// With nothing undone it is empty, or as it was when the system closed the app.
    case movement(undone: Movement?)
    case newLoan(undone: Loan?)
    /// `undone` has every Payment of the save.
    case newPayment(Person, LoanDirection, undone: [Payment])

    var id: Self { self }
}
