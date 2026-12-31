import CoreDomain

extension SnapshotRefusal {
    var title: String {
        switch self {
        case .cannotBeOpened: "No pudimos leer ese archivo"
        case .tooLarge: "Ese archivo es demasiado grande"
        case .empty: "Ese archivo está vacío"
        case .notSnapshot: "Ese archivo no es una copia de JustChill"
        case .damaged: "Esa copia está dañada"
        case .fromNewerApp: "Esa copia es de una versión más nueva"
        case .fromOlderApp: "Esa copia es de una versión anterior"
        }
    }

    /// What to do, and that nothing was lost.
    var text: String {
        "\(advice) Lo que tienes en este teléfono no cambió."
    }

    private var advice: String {
        switch self {
        case .cannotBeOpened: "Si está en la nube, revisa tu internet y vuelve a elegirlo."
        case .tooLarge: "Este teléfono no puede abrirlo."
        case .empty, .notSnapshot: "Busca uno que empiece con «justchill-backup»."
        case .damaged: "Prueba con otra que hayas guardado."
        case .fromNewerApp: "Actualiza JustChill y vuelve a traerla."
        case .fromOlderApp:
            "Actualiza JustChill en el teléfono donde la guardaste, guarda otra copia y tráela."
        }
    }
}
