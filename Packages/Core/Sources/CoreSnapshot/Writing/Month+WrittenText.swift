import CoreDomain
import Foundation

extension Month {
    var fileText: String {
        String(format: "%04d-%02d", year, number)
    }
}
