import CoreDomain
import Foundation

extension Day {
    var fileText: String {
        month.fileText + String(format: "-%02d", number)
    }
}
