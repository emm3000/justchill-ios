import CoreUI

/// The answer at the top of a page: what is left to pay, or that nothing is.
struct FigureText: Equatable {
    let title: String
    let money: MoneyText?
    let detail: String?
}
