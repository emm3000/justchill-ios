import CoreDomain

extension CategoryColor {
    /// What VoiceOver says.
    var name: String {
        switch self {
        case .red: "Rojo"
        case .orange: "Naranja"
        case .yellow: "Amarillo"
        case .green: "Verde"
        case .teal: "Turquesa"
        case .blue: "Azul"
        case .purple: "Morado"
        case .pink: "Rosado"
        case .brown: "Marrón"
        case .gray: "Gris"
        }
    }
}
