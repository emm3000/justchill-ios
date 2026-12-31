import CoreUI

extension SettingsModel.AccountsReading {
    /// Under "Con qué pagas". Nothing while it is read the first time.
    var secondLine: String? {
        switch self {
        case .waiting: nil
        case .read(let accounts): NamesText(accounts.map(\.name))?.text ?? "Todavía no tienes ninguna"
        case .failed: "No pudimos leer con qué pagas"
        }
    }
}
