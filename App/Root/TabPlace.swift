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

    mutating func leave(_ route: Route) {
        // The person can go back before the write of `route` ends.
        if path.last == route { leave() }
    }
}
