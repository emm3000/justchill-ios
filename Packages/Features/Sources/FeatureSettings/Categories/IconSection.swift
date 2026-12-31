import CoreDomain
import CoreUI
import SwiftUI

/// "Dibujo": the icons, and the search that leaves only some of them.
struct IconSection: View {
    let edited: EditedCategory
    let onPick: (CategoryIcon) -> Void

    /// Nil while the search is closed.
    @State private var searchedWord: String?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        let icons = edited.icons(matching: searchedWord ?? "")
        Section {
            if searchedWord != nil { searchField }
            if icons.isEmpty {
                Text(verbatim: noIconsText)
                    .foregroundStyle(.secondary)
            } else {
                IconGrid(icons: icons, pickedID: edited.iconID, colorID: edited.colorID, onPick: onPick)
            }
        } header: {
            HStack {
                SectionHeader(title: "Dibujo")
                Spacer()
                if searchedWord == nil {
                    Button("Buscar un dibujo", systemImage: "magnifyingglass") {
                        searchedWord = ""
                        isSearchFocused = true
                    }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
                }
            }
        }
        .onChange(of: icons.isEmpty ? noIconsText : nil) { _, text in
            if let text { AccessibilityNotification.Announcement(text).post() }
        }
    }

    private var searchField: some View {
        HStack {
            TextField(
                text: Binding(get: { searchedWord ?? "" }, set: { searchedWord = $0 }),
                prompt: Text(verbatim: "ej. perro")
            ) {
                Text(verbatim: "Buscar un dibujo")
            }
            .focused($isSearchFocused)
            Button("Cerrar la búsqueda", systemImage: "xmark.circle.fill") { searchedWord = nil }
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
                .buttonStyle(.plain)
        }
    }

    private var noIconsText: String {
        "No hay dibujos para «\(searchedWord ?? "")». Prueba con otra palabra."
    }
}

#if DEBUG
#Preview {
    Form {
        IconSection(edited: EditedCategory(PreviewCategories.pets, touched: TouchedValues())) { _ in }
    }
    .neutralTint()
}
#endif
