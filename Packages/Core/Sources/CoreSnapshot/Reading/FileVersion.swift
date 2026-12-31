/// The version of a file, which is looked at before anything else in it: another version can have another shape.
enum FileVersion: Decodable {
    case older
    case readable
    case newer

    private enum CodingKeys: CodingKey {
        case schemaVersion
        case exportedAt
    }

    init(from decoder: any Decoder) throws {
        let names = try decoder.container(keyedBy: CodingKeys.self)
        // The first version did not write its number.
        if !names.contains(.schemaVersion), names.contains(.exportedAt) {
            self = .older
            return
        }
        switch try names.decode(Int64.self, forKey: .schemaVersion) {
        case SnapshotFile.schemaVersion: self = .readable
        case 1..<SnapshotFile.schemaVersion: self = .older
        case (SnapshotFile.schemaVersion + 1)...: self = .newer
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .schemaVersion, in: names, debugDescription: "No version is below 1.")
        }
    }
}
