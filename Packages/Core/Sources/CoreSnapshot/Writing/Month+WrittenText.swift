import CoreDomain
import Foundation

extension Month {
    /// `2026-07`.
    var fileText: String {
        String(format: "%04d-%02d", year, number)
    }
}
