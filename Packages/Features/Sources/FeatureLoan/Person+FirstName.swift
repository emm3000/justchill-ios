import CoreDomain

extension Person {
    /// The first word of the name: "Ana" of "Ana Torres".
    var firstName: String {
        name.split(whereSeparator: \.isWhitespace).first.map { String($0) } ?? name
    }
}
