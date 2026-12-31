/// JSON to be written. `JSONEncoder` does not keep the order of the names, and the file promises one.
indirect enum JSONValue {
    case null
    case number(Int64)
    case text(String)
    case list([JSONValue])
    case object([(name: String, value: JSONValue)])

    private static let indentation = "    "

    /// With line breaks and four spaces for each level, so that a person can read it.
    func text(level: Int = 0) -> String {
        switch self {
        case .null: "null"
        case .number(let number): String(number)
        case .text(let text): text.quoted
        case .list(let values):
            JSONValue.block("[", values.map { $0.text(level: level + 1) }, "]", level: level)
        case .object(let members):
            JSONValue.block(
                "{", members.map { "\($0.name.quoted): \($0.value.text(level: level + 1))" }, "}", level: level)
        }
    }

    private static func block(_ opening: String, _ lines: [String], _ closing: String, level: Int) -> String {
        guard !lines.isEmpty else { return opening + closing }
        let margin = String(repeating: indentation, count: level)
        let inner = lines.map { margin + indentation + $0 }.joined(separator: ",\n")
        return "\(opening)\n\(inner)\n\(margin)\(closing)"
    }
}

extension String {
    /// Between quotes, with what JSON does not allow inside them escaped.
    fileprivate var quoted: String {
        var result = String.UnicodeScalarView()
        for scalar in unicodeScalars {
            switch scalar {
            case "\"": result.append(contentsOf: "\\\"".unicodeScalars)
            case "\\": result.append(contentsOf: "\\\\".unicodeScalars)
            case "\n": result.append(contentsOf: "\\n".unicodeScalars)
            case "\r": result.append(contentsOf: "\\r".unicodeScalars)
            case "\t": result.append(contentsOf: "\\t".unicodeScalars)
            case "\0"..<" ": result.append(contentsOf: scalar.escapedByNumber.unicodeScalars)
            default: result.append(scalar)
            }
        }
        return "\"\(String(result))\""
    }
}

extension Unicode.Scalar {
    /// `\u001F`: always four hexadecimal digits. Only for the control characters, which have two at most.
    fileprivate var escapedByNumber: String {
        let digits = String(value, radix: 16, uppercase: true)
        return "\\u" + String(repeating: "0", count: 4 - digits.count) + digits
    }
}
