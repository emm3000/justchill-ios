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

    /// With a `searchedWord` the search starts open.
    init(edited: EditedCategory, searchedWord: String? = nil, onPick: @escaping (CategoryIcon) -> Void) {
        self.edited = edited
        self.onPick = onPick
        _searchedWord = State(initialValue: searchedWord)
    }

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
        NoIconsText(word: searchedWord ?? "").text
    }
}

#if DEBUG
private struct IconSectionPreview: View {
    var searchedWord: String?

    var body: some View {
        Form {
            IconSection(
                edited: EditedCategory(PreviewCategories.pets, touched: TouchedValues()), searchedWord: searchedWord
            ) { _ in }
        }
        .neutralTint()
    }
}

#Preview("Search closed") {
    IconSectionPreview()
}

#Preview("Search open") {
    IconSectionPreview(searchedWord: "agua")
}

#Preview("Nothing found") {
    IconSectionPreview(searchedWord: "dinosaurio")
}
#endif
