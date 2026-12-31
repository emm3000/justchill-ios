/// The answer at the top of a page: a figure under its title, or a title that says there is none.
public struct FigureText: Equatable {
    public let title: String
    public let money: MoneyText?
    public let detail: String?

    public init(title: String, money: MoneyText?, detail: String?) {
        self.title = title
        self.money = money
        self.detail = detail
    }
}
