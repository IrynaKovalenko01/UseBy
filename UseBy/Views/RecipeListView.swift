import SwiftUI
import SwiftData

/// The Cook tab. Suggests recipes that use the pantry items expiring soonest,
/// ranked by RecipeRanker through RecipeViewModel.
struct RecipeListView: View {
    @Query(sort: \PantryItem.expiryDate) private var pantryItems: [PantryItem]
    @State private var viewModel = RecipeViewModel()

    /// Changes whenever a pantry item is added, removed, renamed, or given a
    /// new date, so suggestions reload to match the pantry.
    private var pantryKey: String {
        pantryItems
            .map { "\($0.name)|\($0.expiryDate.timeIntervalSince1970)" }
            .joined(separator: ",")
    }

    var body: some View {
        NavigationStack {
            Group {
                if pantryItems.isEmpty {
                    ContentUnavailableView(
                        "Nothing to Cook",
                        systemImage: "cart",
                        description: Text("Add items to your pantry to get recipe suggestions.")
                    )
                } else if viewModel.isLoading || !viewModel.hasLoaded {
                    ProgressView("Finding recipes that use what expires first…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.errorMessage {
                    ContentUnavailableView {
                        Label("Recipes Unavailable", systemImage: "fork.knife")
                    } description: {
                        Text(error)
                    } actions: {
                        Button("Try Again") {
                            Task { await reload() }
                        }
                    }
                } else if viewModel.queriedIngredients.isEmpty {
                    ContentUnavailableView(
                        "Everything Has Expired",
                        systemImage: "exclamationmark.triangle",
                        description: Text("Recipes only use food that hasn't expired. Add fresh groceries to get suggestions.")
                    )
                } else if viewModel.rankedRecipes.isEmpty {
                    ContentUnavailableView {
                        Label("No Recipes Found", systemImage: "magnifyingglass")
                    } description: {
                        Text("Spoonacular didn't find recipes for your pantry items.")
                    } actions: {
                        Button("Try Again") {
                            Task { await reload() }
                        }
                    }
                } else {
                    recipeList
                }
            }
            // Puts the off-white color behind the whole screen.
            .background(Color.cozyCream)
            .navigationTitle("Cook")
            .task(id: pantryKey) {
                await reload()
            }
        }
        // Makes accents dark plum, like the other tabs.
        .tint(.cozyBrown)
        .preferredColorScheme(.light)
    }

    private var recipeList: some View {
        List {
            Section {
                ForEach(viewModel.rankedRecipes) { ranked in
                    NavigationLink {
                        RecipeDetailView(recipeID: ranked.recipe.id, title: ranked.recipe.title)
                    } label: {
                        RecipeRowView(ranked: ranked)
                    }
                    .listRowBackground(Color.cozyCard)
                }
            } header: {
                // Tells the user which items the suggestions are built around.
                Text("Using what expires first: \(viewModel.queriedIngredients.joined(separator: ", "))")
                    .textCase(nil)
            }
        }
        // Hides the default gray list background.
        .scrollContentBackground(.hidden)
        .refreshable {
            await reload()
        }
    }

    private func reload() async {
        await viewModel.load(pantry: pantryItems.map(PantryIngredient.init(item:)))
    }
}

/// One recipe suggestion: title, the expiring pantry items it uses, and how
/// many ingredients the user has or is missing.
struct RecipeRowView: View {
    let ranked: RankedRecipe

    /// More than three chips do not fit on one line.
    private let maxChips = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ranked.recipe.title)
                .font(.headline)
                .foregroundStyle(Color.cozyBrown)

            if !ranked.matches.isEmpty {
                HStack(spacing: 6) {
                    ForEach(Array(ranked.matches.prefix(maxChips)), id: \.name) { item in
                        UrgencyChip(item: item)
                    }
                    if ranked.matches.count > maxChips {
                        Text("+\(ranked.matches.count - maxChips)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            HStack(spacing: 12) {
                if let used = ranked.recipe.usedIngredientCount {
                    Label("\(used) you have", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                if let missing = ranked.recipe.missedIngredientCount, missing > 0 {
                    Label("\(missing) missing", systemImage: "xmark.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// A small capsule like "Spinach · 2 days", tinted with the item's urgency color.
private struct UrgencyChip: View {
    let item: PantryIngredient

    private var daysText: String {
        switch item.daysLeft {
        case ..<1: return "today"
        case 1: return "1 day"
        default: return "\(item.daysLeft) days"
        }
    }

    var body: some View {
        Text("\(item.name) · \(daysText)")
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(item.urgency.textColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(item.urgency.color.opacity(0.2), in: Capsule())
    }
}

#Preview {
    RecipeListView()
        .modelContainer(for: [PantryItem.self, ShoppingItem.self], inMemory: true)
}
