struct PercentageText {
    let text: String

    init(_ percentage: Int) {
        text = percentage == 0 ? "< 1 %" : "\(percentage) %"
    }
}
