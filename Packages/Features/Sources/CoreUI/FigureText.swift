public struct FigureText: Equatable {
    public let title: String
    public let money: MoneyText?
    public let detail: String?
    public let needsAttention: Bool

    public init(title: String, money: MoneyText?, detail: String?, needsAttention: Bool = false) {
        self.title = title
        self.money = money
        self.detail = detail
        self.needsAttention = needsAttention
    }
}
