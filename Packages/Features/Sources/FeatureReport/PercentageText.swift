/// A share as it is written: "65 %", or "< 1 %" for one that was left with 0.
struct PercentageText {
    let text: String

    init(_ percentage: Int) {
        text = percentage == 0 ? "< 1 %" : "\(percentage) %"
    }
}
