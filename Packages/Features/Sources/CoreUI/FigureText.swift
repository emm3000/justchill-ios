/// The answer at the top of a page: a figure under its title, or a title that says there is none.
public struct FigureText: Equatable {
    public let title: String
    public let money: MoneyText?
    public let detail: String?
    /// Over the limit: the title gets a colour and a sign.
    public let needsAttention: Bool

    public init(title: String, money: MoneyText?, detail: String?, needsAttention: Bool = false) {
        self.title = title
        self.money = money
        self.detail = detail
        self.needsAttention = needsAttention
    }
}
