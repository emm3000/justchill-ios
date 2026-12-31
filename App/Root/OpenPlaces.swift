// A Restore closes everything by starting this again, so whatever can be open over a tab has to be here.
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
