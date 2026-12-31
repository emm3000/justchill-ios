import SwiftUI

/// Privacidad: what the app does with the data. Nothing here is read, so nothing can fail.
/// If a note stops being true, `docs/product/settings.md` says what changes with it.
public struct PrivacyScreen: View {
    private struct Note {
        let title: String
        let text: String
    }

    private static let notes = [
        Note(
            title: "Tu plata vive en tu teléfono",
            text: "Lo que anotas se guarda aquí. Nosotros no lo recibimos."),
        Note(
            title: "La copia de tu iPhone",
            text: """
                Si tienes activada la copia en iCloud, o guardas una en tu computadora, ahí va también lo que anotas. \
                Esa copia es tuya. Nosotros no la vemos.
                """),
        Note(
            title: "No miramos ni vendemos",
            text: """
                No hay anuncios ni seguimiento. La app no se conecta a internet ni nos manda nada. \
                Si en los ajustes de tu iPhone aceptas compartir datos con los desarrolladores, \
                Apple puede pasarnos informes de uso y de fallas, nunca lo que anotaste.
                """),
        Note(
            title: "Los archivos son tuyos",
            text: "Cuando guardas una copia en un archivo, tú decides dónde queda y a quién se la das."),
        Note(
            title: "Si cambias de teléfono",
            text: """
                Guarda antes una copia en un archivo. Sin ella no podemos recuperar lo que anotaste. \
                Al configurar el teléfono nuevo puedes traer también la copia de tu iPhone, \
                pero a esa le puede faltar lo último.
                """),
    ]

    public init() {}

    public var body: some View {
        List(Self.notes, id: \.title) { note in
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: note.title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: note.text)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(Text(verbatim: "Privacidad"))
    }
}

#if DEBUG
#Preview("Usual text") {
    NavigationStack { PrivacyScreen() }
}

#Preview("Largest text") {
    NavigationStack { PrivacyScreen() }
        .dynamicTypeSize(.accessibility5)
}
#endif
