import CoreUI
import FeatureReport
import FeatureSettings
import SwiftUI

/// Resumen.
struct ReportTab: View {
    let container: AppContainer
    let messages: MessageModel
    @Binding var place: TabPlace
    let onOpenPad: (Pad) -> Void
    let onRestored: (RestoredCopy) -> Void
    let onLeaveForHome: (String) -> Void

    var body: some View {
        TabStack(
            container: container, messages: messages, onOpenPad: onOpenPad, place: $place, onRestored: onRestored,
            onLeaveForHome: onLeaveForHome
        ) {
            MonthReportScreen(
                model: container.makeMonthReportModel(),
                onOpenCategory: { place.open(.category($0, $1)) }
            )
        } bottomButton: {
            EmptyView()
        }
    }
}
