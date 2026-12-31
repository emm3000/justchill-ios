import CoreDomain
import CoreUI
import SwiftUI

/// The last Months, each with its bar. Resumen and the page of a Category show it.
struct LastMonthsSection: View {
    let lastMonths: LastMonths
    /// Whether the last one, which is the one shown, is the current Month.
    let isCurrent: Bool

    var body: some View {
        Section {
            ViewThatFits(in: .horizontal) {
                MonthColumns(months: lastMonths.months, shownColor: shownColor)
                MonthRows(months: lastMonths.months, shownColor: shownColor)
                    // Without its own height, `ViewThatFits` draws the Amounts smaller than their size.
                    .fixedSize(horizontal: false, vertical: true)
            }
        } header: {
            SectionHeader(title: lastMonths.title(isCurrent: isCurrent), detail: lastMonths.captionText)
        }
    }

    private var shownColor: Color {
        isCurrent ? AppColor.accent : .primary
    }
}

#if DEBUG
import CoreTesting

private struct LastMonthsPreview: View {
    var isCurrent = true
    var hasLimits = true

    var body: some View {
        List {
            if let lastMonths = PreviewReport.report(hasLimits: hasLimits)?.lastMonths {
                LastMonthsSection(lastMonths: lastMonths, isCurrent: isCurrent)
            }
        }
    }
}

#Preview("Two limits") {
    LastMonthsPreview()
}

#Preview("No limit") {
    LastMonthsPreview(hasLimits: false)
}

#Preview("Up to a Month that is not the current one") {
    LastMonthsPreview(isCurrent: false)
}

#Preview("Largest text") {
    LastMonthsPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
