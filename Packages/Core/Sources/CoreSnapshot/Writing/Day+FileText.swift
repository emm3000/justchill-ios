import CoreDomain
import Foundation

extension Day {
    /// `2026-07-05`.
    var fileText: String {
        month.fileText + String(format: "-%02d", number)
    }
}

extension Month {
    /// `2026-07`.
    var fileText: String {
        String(format: "%04d-%02d", year, number)
    }
}
