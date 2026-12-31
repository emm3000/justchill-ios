import CoreDomain

extension Person {
    var firstName: String {
        name.split(whereSeparator: \.isWhitespace).first.map { String($0) } ?? name
    }
}
