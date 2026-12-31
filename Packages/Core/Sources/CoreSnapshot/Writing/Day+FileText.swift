import CoreDomain
import Foundation

extension Day {
    /// `2026-07-05`.
    var fileText: String {
        month.fileText + String(format: "-%02d", number)
    }
}
