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
}
