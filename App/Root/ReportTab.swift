import CoreUI
import FeatureReport
import SwiftUI

/// Resumen.
struct ReportTab: View {
    let container: AppContainer
    let messages: MessageModel

    @State private var place = TabPlace()

    var body: some View {
        TabStack(container: container, messages: messages, place: $place) {
            MonthReportScreen(
                model: container.makeMonthReportModel(),
                onOpenCategory: { place.open(.category($0, $1)) }
            )
        } bottomButton: {
            EmptyView()
        }
    }
}
