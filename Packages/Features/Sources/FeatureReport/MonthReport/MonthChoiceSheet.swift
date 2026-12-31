import CoreDomain
import CoreUI
import SwiftUI

/// Opened by the title of Resumen. Picking a Month closes it.
struct MonthChoiceSheet: View {
    let shown: Month
    /// Oldest first.
    let months: [Month]
    let today: Day
    let onPick: (Month) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { list in
                List(months, id: \.self, rowContent: row)
                    .onAppear { list.scrollTo(shown, anchor: .center) }
            }
            .neutralTint()
            .navigationTitle(MonthText(shown).withYear)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ month: Month) -> some View {
        Button {
            onPick(month)
            dismiss()
        } label: {
            HStack {
                Text(verbatim: MonthText(month).short(today: today))
                    .foregroundStyle(.primary)
                Spacer()
                if month == shown {
                    Image(systemName: "checkmark")
                }
            }
        }
        .accessibilityLabel(Text(verbatim: MonthText(month).withYear))
        .accessibilityAddTraits(month == shown ? .isSelected : [])
    }
}

#if DEBUG
import CoreTesting

private struct MonthChoicePreview: View {
    private let months = PreviewReport.today.month.lastMonths

    var body: some View {
        MonthChoiceSheet(
            shown: PreviewReport.today.month, months: months, today: PreviewReport.today, onPick: { _ in })
    }
}

#Preview("Usual text") {
    MonthChoicePreview()
}

#Preview("Largest text") {
    MonthChoicePreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
