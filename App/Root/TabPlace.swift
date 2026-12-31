/// Where one tab is: what is pushed over its first screen.
struct TabPlace {
    var path: [Route] = []

    var isEditing: Bool {
        path.contains(where: \.isEditing)
    }

    mutating func open(_ route: Route) {
        path.append(route)
    }

    mutating func leave() {
        _ = path.popLast()
    }

    /// Leaves `route` only while it is still the page on top: the person can go back before its write ends.
    mutating func leave(_ route: Route) {
        if path.last == route { leave() }
    }
}
