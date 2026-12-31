import CoreDomain
import Foundation

func category(_ name: String, _ type: CategoryType = .spend, createdAt seconds: Double = 0) -> CoreDomain.Category {
    CoreDomain.Category(
        id: CategoryID(name),
        name: name,
        iconID: "food",
        colorID: "orange",
        type: type,
        createdAt: Date(timeIntervalSince1970: seconds)
    )
}

/// A use saved at the time it is dated, unless `savedAt` says another one. Both are local to `zone`.
func use(_ name: String, at dated: String, savedAt saved: String? = nil, in zone: TimeZone = .gmt) throws -> CategoryUse
{
    let occurredAt = try occurredAt(dated, in: zone)
    let formatter = ISO8601DateFormatter()
    formatter.timeZone = zone
    formatter.formatOptions.remove(.withTimeZone)
    guard let savedAt = formatter.date(from: saved ?? dated) else {
        throw DomainError.impossibleOccurredAt
    }
    return CategoryUse(categoryID: CategoryID(name), occurredAt: occurredAt, savedAt: savedAt)
}

private func occurredAt(_ text: String, in zone: TimeZone) throws -> OccurredAt {
    let parts = text.split(whereSeparator: { "-T:".contains($0) }).compactMap { Int($0) }
    return try OccurredAt(
        year: parts[0], month: parts[1], day: parts[2], hour: parts[3], minute: parts[4], second: parts[5])
}
