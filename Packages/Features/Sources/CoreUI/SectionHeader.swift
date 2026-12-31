import SwiftUI

public struct SectionHeader: View {
    private let title: String
    private let detail: String?

    public init(title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: title)
                Spacer()
                detailText
            }
            VStack(alignment: .leading) {
                Text(verbatim: title)
                detailText
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var detailText: some View {
        if let detail {
            Text(verbatim: detail)
        }
    }
}
