/// The tab on screen and everything that is open over the first screen of each one. They are together so that a Restore
/// can close them all by starting again: whatever is added here is closed too.
struct OpenPlaces {
    enum Tab {
        case home, report, debts
    }

    var tab = Tab.home
    var home = TabPlace()
    var report = TabPlace()
    var debts = TabPlace()
    var pad: Pad?

    mutating func closeTabOnScreenAndShowHome() {
        switch tab {
        case .home: break
        case .report: report = TabPlace()
        case .debts: debts = TabPlace()
        }
        home = TabPlace()
        tab = .home
    }
}
