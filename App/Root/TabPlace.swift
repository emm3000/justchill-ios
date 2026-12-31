/// Where one tab is: what is pushed over its first screen, and what the last save or delete made in it says.
struct TabPlace {
    var path: [Route] = []
    /// While it is on screen.
    var message: String?

    mutating func open(_ route: Route) {
        message = nil
        path.append(route)
    }

    mutating func leave(saying text: String) {
        message = text
        _ = path.popLast()
    }
}
