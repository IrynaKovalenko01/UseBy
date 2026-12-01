import SwiftUI
import SwiftData

/// Mohd Ramzan - 11/30/2026

/// The "done" screen at the end of cooking mode. Lists the pantry items the
/// recipe used so the user can choose what to take out of the pantry and how
/// much. Unchecked items are kept as they are.
struct MarkIngredientsUsedView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PantryItem.expiryDate) private var pantryItems: [PantryItem]

    let recipeTitle: String
    /// Every ingredient name in the recipe, matched against the pantry.
    let ingredientNames: [String]
    /// Called after saving or skipping, to close cooking mode.
    let onDone: () -> Void

    /// How many of each checked item was used. Items missing from here are kept.
    @State private var amountsUsed: [PersistentIdentifier: Int] = [:]
    @State private var didPrefill = false
    @State private var saveError: String?

    private var matchingItems: [PantryItem] {
        PantryUsage.pantryItems(usedBy: ingredientNames, from: pantryItems)
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.paletteGreen)
                    Text("Nice work!")
                        .font(.title2.bold())
                        .foregroundStyle(Color.cozyBrown)
                    Text("You finished \(recipeTitle).")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            if matchingItems.isEmpty {
                Section {
                    Text("None of your pantry items matched this recipe's ingredients, so there's nothing to update.")
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(Color.cozyCard)
            } else {
                Section {
                    ForEach(matchingItems) { item in
                        row(for: item)
                    }
                } header: {
                    Text("What did you use?")
                } footer: {
                    Text("Checked items go down by the amount you pick. An item is removed from your pantry when none is left.")
                }
                .listRowBackground(Color.cozyCard)
            }

            if let saveError {
                Section {
                    Text(saveError)
                        .foregroundStyle(.red)
                }
                .listRowBackground(Color.cozyCard)
            }
        }
        // Hides the default gray background.
        .scrollContentBackground(.hidden)
        .background(Color.cozyCream)
        .safeAreaInset(edge: .bottom) {
            bottomButtons
        }
        .onAppear(perform: prefillSelections)
    }

    private func row(for item: PantryItem) -> some View {
        let id = item.persistentModelID
        let isSelected = amountsUsed[id] != nil

        return VStack(alignment: .leading, spacing: 8) {
            Button {
                toggle(item)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(Color.cozyBrown)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(.headline)
                            .foregroundStyle(Color.cozyBrown)
                        Text("\(item.storage.rawValue) · Qty \(item.quantity)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                // Makes the whole row tappable, not just the text.
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])

            // Only items with more than one unit need a "how many" control.
            if isSelected, item.quantity > 1 {
                Stepper(
                    "Used \(amountsUsed[id] ?? 1) of \(item.quantity)",
                    value: amountBinding(for: item),
                    in: 1...item.quantity
                )
            }
        }
        .padding(.vertical, 4)
    }

    private var bottomButtons: some View {
        VStack(spacing: 10) {
            if matchingItems.isEmpty {
                Button {
                    onDone()
                } label: {
                    Text("Done")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button {
                    saveChanges()
                } label: {
                    Text("Update Pantry")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .disabled(amountsUsed.isEmpty)
                .accessibilityIdentifier("updatePantryButton")

                Button("Skip, keep everything") {
                    onDone()
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color.cozyCream)
    }

    /// Checks every matching item that hasn't expired, with one unit used.
    /// Runs once, so it doesn't undo the user's choices if the view refreshes.
    private func prefillSelections() {
        guard !didPrefill else { return }
        didPrefill = true
        for item in matchingItems where item.urgency != .expired {
            amountsUsed[item.persistentModelID] = 1
        }
    }

    private func toggle(_ item: PantryItem) {
        let id = item.persistentModelID
        if amountsUsed[id] == nil {
            amountsUsed[id] = 1
        } else {
            amountsUsed[id] = nil
        }
    }

    private func amountBinding(for item: PantryItem) -> Binding<Int> {
        let id = item.persistentModelID
        return Binding(
            get: { amountsUsed[id] ?? 1 },
            set: { amountsUsed[id] = $0 }
        )
    }

    private func saveChanges() {
        // Copy the list first, because deleting items changes the query.
        let items = matchingItems
        for item in items {
            guard let amount = amountsUsed[item.persistentModelID] else { continue }
            PantryUsage.markUsed(item, amount: amount, in: modelContext)
        }

        do {
            try modelContext.save()
            onDone()
        } catch {
            modelContext.rollback()
            saveError = "Couldn't update your pantry. Please try again."
        }
    }
}
