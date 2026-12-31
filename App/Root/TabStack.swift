import CoreDomain
import CoreUI
import FeatureLoan
import FeatureReport
import FeatureSettings
import FeatureTransaction
import SwiftUI

/// One tab: its first screen and the pages pushed over it, all of them with the messages of the app.
struct TabStack<FirstScreen: View, BottomButton: View>: View {
    let container: AppContainer
    let messages: MessageModel
    let onOpenPad: (Pad) -> Void
    @Binding var place: TabPlace
    /// A copy took the place of the whole ledger, so no page is about what is stored any more.
    let onRestored: (RestoredCopy) -> Void
    let onLeaveForHome: (String) -> Void
    @ViewBuilder let firstScreen: FirstScreen
    /// Under the message, always at hand.
    @ViewBuilder let bottomButton: BottomButton

    var body: some View {
        NavigationStack(path: $place.path) {
            firstScreen
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 0) {
                        messageLines
                        bottomButton
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    screen(for: route)
                        .safeAreaInset(edge: .bottom) { messageLines }
                }
        }
        .onChange(of: place.isEditing) { messages.editingChanged(isEditing: place.isEditing) }
    }

    private var messageLines: some View {
        MessageLines(
            offer: messages.offer,
            notice: messages.notice,
            onUndo: { Task { await messages.undo() } },
            onDismiss: messages.dismissOffer
        )
    }

    @ViewBuilder
    private func screen(for route: Route) -> some View {
        switch route {
        case .accounts:
            AccountsScreen(model: container.makeAccountsModel())
                .toolbarVisibility(.hidden, for: .tabBar)
        case .categories:
            CategoriesScreen(
                model: container.makeCategoriesModel(),
                onOpen: { place.open(.editCategory($0)) },
                onNew: { place.open(.newCategory($0)) }
            )
        case .category(let category, let month):
            CategoryReportScreen(
                model: container.makeCategoryReportModel(of: category, in: month),
                onOpenMovement: { place.open(.movement($0)) }
            )
        case .editCategory(let categoryID):
            categoryForm(container.makeCategoryFormModel(for: categoryID))
        case .limit:
            LimitPadScreen(model: container.makeLimitPadModel(), onLeave: { place.leave(.limit) })
                .toolbarVisibility(.hidden, for: .tabBar)
        case .loan(let loanID):
            EditLoanScreen(
                model: container.makeEditLoanModel(for: loanID),
                onSaved: finishChanges,
                onDeleted: { deleted, text in
                    messages.offerUndo(of: text.text) { () async throws(DomainError) in
                        try await container.loans.undoDeleting(deleted)
                    }
                    place.leave()
                }
            )
            .toolbarVisibility(.hidden, for: .tabBar)
        case .movement(let movementID):
            EditMovementScreen(
                model: container.makeEditMovementModel(for: movementID),
                // Both hide the tabs too: a tap on the open one would empty the path under them.
                newCategoryPage: { new, onCreated in
                    CategoryFormScreen(model: container.makeCategoryFormModel(for: new), onCreated: onCreated)
                        .toolbarVisibility(.hidden, for: .tabBar)
                },
                accountsPage: { onAdded in
                    AccountsScreen(model: container.makeAccountsModel(), onAdded: onAdded)
                        .toolbarVisibility(.hidden, for: .tabBar)
                },
                onSplit: { place.open(.split($0)) },
                onSaved: finishChanges,
                onDeleted: { deleted, category in
                    messages.offerUndo(of: DeletedText(deleted.movement, in: category).text) {
                        () async throws(DomainError) in
                        try await container.movements.undoDeleting(deleted)
                    }
                    place.leave()
                }
            )
            // A tap on the tab that is already open empties its path, and typed changes would go without asking.
            // Every page that edits hides the tabs for this reason.
            .toolbarVisibility(.hidden, for: .tabBar)
        case .newCategory(let type):
            categoryForm(container.makeCategoryFormModel(newOf: type))
        case .payment(let paymentID):
            EditPaymentScreen(
                model: container.makeEditPaymentModel(for: paymentID),
                onSaved: finishChanges,
                onDeleted: { deleted, text in
                    messages.offerUndo(of: text.text) { () async throws(DomainError) in
                        try await container.loans.undoDeleting(deleted)
                    }
                    place.leave()
                }
            )
            .toolbarVisibility(.hidden, for: .tabBar)
        case .person(let person, let direction):
            PersonDebtsScreen(
                model: container.makePersonDebtsModel(for: person, direction),
                onAddPayment: { onOpenPad(.newPayment($0, $1, undone: [])) },
                onOpenLoan: { place.open(.loan($0)) },
                onOpenPayment: { place.open(.payment($0)) },
                onRequestCopied: { messages.say("Mensaje copiado") }
            )
        case .privacy:
            PrivacyScreen()
        case .restore:
            RestoreScreen(model: container.restore, onRestored: onRestored, onCopySaved: sayCopySaved)
        case .search:
            SearchScreen(model: container.makeSearchModel(), onOpenMovement: { place.open(.movement($0)) })
        case .settings:
            SettingsScreen(
                model: container.makeSettingsModel(),
                exports: container.exports,
                version: container.version,
                onOpenLimit: { place.open(.limit) },
                onOpenCategories: { place.open(.categories) },
                onOpenAccounts: { place.open(.accounts) },
                onOpenRestore: { place.open(.restore) },
                onOpenPrivacy: { place.open(.privacy) },
                onCopySaved: sayCopySaved
            )
        case .split(let movementID):
            SplitScreen(
                model: container.makeSplitModel(for: movementID),
                onSaved: { onLeaveForHome(SavedSplitText($0).text) },
                onGone: { onLeaveForHome("Ese gasto ya no está") }
            )
            .toolbarVisibility(.hidden, for: .tabBar)
        }
    }

    private func finishChanges() {
        messages.say("Cambios guardados")
        place.leave()
    }

    private func sayCopySaved() {
        messages.say("Listo, tu copia quedó guardada.")
    }

    private func categoryForm(_ model: CategoryFormModel) -> some View {
        CategoryFormScreen(
            model: model,
            onCreated: { created in
                messages.say("Categoría «\(created.name)» creada")
                place.leave()
            },
            onSaved: finishChanges,
            onDeleted: { deleted in
                messages.say("Categoría «\(deleted.name)» borrada")
                place.leave()
            }
        )
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}
