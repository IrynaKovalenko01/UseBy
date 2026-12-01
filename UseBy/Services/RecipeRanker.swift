import Foundation

/// Mohd Ramzan - 11/30/2026

/// The parts of a pantry item the recipe ranker needs. Keeping this separate
/// from the SwiftData model lets the ranker stay a pure function that is easy
/// to unit test.
struct PantryIngredient: Equatable {
    let name: String
    let daysLeft: Int
    let urgency: Urgency
}

extension PantryIngredient {
    /// Copies the values the ranker needs from a saved pantry item.
    init(item: PantryItem) {
        self.init(name: item.name, daysLeft: item.daysLeft, urgency: item.urgency)
    }
}

/// A recipe suggestion plus the pantry items it would use up.
struct RankedRecipe: Identifiable {
    let recipe: SpoonacularRecipe
    /// Pantry items this recipe uses, soonest to expire first.
    let matches: [PantryIngredient]
    /// Higher means the recipe uses more food that is about to go bad.
    let score: Int

    var id: Int { recipe.id }
}

/// Ranks recipes by how urgently their ingredients need to be used.
/// No networking and no SwiftData here, only plain inputs and outputs.
enum RecipeRanker {
    /// Spoonacular gives better results with a short ingredient list, so only
    /// the items expiring soonest are sent.
    static let maxQueryIngredients = 8

    /// How much using one pantry item is worth. Expired items count for
    /// nothing because the app should not push people to cook with food that
    /// has already gone bad.
    static func weight(for urgency: Urgency) -> Int {
        switch urgency {
        case .urgent: return 5
        case .soon: return 3
        case .safe: return 1
        case .expired: return 0
        }
    }

    /// Picks the ingredient names to send to Spoonacular: skips expired items,
    /// orders by soonest expiry, removes duplicate names, and stops at `limit`.
    static func queryIngredients(
        from pantry: [PantryIngredient],
        limit: Int = maxQueryIngredients
    ) -> [String] {
        let usable = pantry
            .filter { $0.urgency != .expired }
            .sorted { ($0.daysLeft, $0.name) < ($1.daysLeft, $1.name) }

        var seen = Set<String>()
        var names: [String] = []
        for item in usable where names.count < limit {
            let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = trimmed.lowercased()
            guard !key.isEmpty, !seen.contains(key) else { continue }
            seen.insert(key)
            names.append(trimmed)
        }
        return names
    }

    /// Scores each recipe by the urgency of the pantry items it uses, then
    /// sorts: highest score first, then fewest missing ingredients, then title.
    static func rank(
        _ recipes: [SpoonacularRecipe],
        pantry: [PantryIngredient]
    ) -> [RankedRecipe] {
        let usable = pantry.filter { $0.urgency != .expired }

        let ranked = recipes.map { recipe -> RankedRecipe in
            let usedNames = (recipe.usedIngredients ?? []).map(\.name)

            // Two pantry entries with the same name (for example two cartons
            // of milk) only count once, using the one that expires first.
            var seenNames = Set<String>()
            let usedPantryItems = usable
                .filter { item in
                    usedNames.contains { isMatch(ingredient: $0, pantryName: item.name) }
                }
                .sorted { ($0.daysLeft, $0.name) < ($1.daysLeft, $1.name) }
                .filter { seenNames.insert($0.name.lowercased()).inserted }

            let score = usedPantryItems.reduce(0) { $0 + weight(for: $1.urgency) }
            return RankedRecipe(recipe: recipe, matches: usedPantryItems, score: score)
        }

        return ranked.sorted(by: isRankedHigher)
    }

    /// True when every word of one name appears in the other, ignoring case
    /// and plurals. "baby spinach" matches "Organic Baby Spinach" and "eggs"
    /// matches "Egg", but "buttermilk" does not match "Milk".
    static func isMatch(ingredient: String, pantryName: String) -> Bool {
        let ingredientWords = Set(words(in: ingredient))
        let pantryWords = Set(words(in: pantryName))
        guard !ingredientWords.isEmpty, !pantryWords.isEmpty else { return false }
        return ingredientWords.isSubset(of: pantryWords) || pantryWords.isSubset(of: ingredientWords)
    }

    private static func isRankedHigher(_ first: RankedRecipe, _ second: RankedRecipe) -> Bool {
        if first.score != second.score {
            return first.score > second.score
        }
        let firstMissing = first.recipe.missedIngredientCount ?? Int.max
        let secondMissing = second.recipe.missedIngredientCount ?? Int.max
        if firstMissing != secondMissing {
            return firstMissing < secondMissing
        }
        return first.recipe.title < second.recipe.title
    }

    /// Lowercased words with plurals removed. Numbers and one-letter words
    /// are dropped, so "2% Milk" becomes ["milk"].
    private static func words(in name: String) -> [String] {
        name.lowercased()
            .split(whereSeparator: { !$0.isLetter })
            .map { singular(String($0)) }
            .filter { $0.count > 1 }
    }

    /// A simple plural remover. It only has to be consistent, because it is
    /// applied to both names before they are compared.
    private static func singular(_ word: String) -> String {
        if word.hasSuffix("ies"), word.count > 4 {
            return String(word.dropLast(3)) + "y"
        }
        if word.hasSuffix("oes") {
            return String(word.dropLast(2))
        }
        if word.hasSuffix("s"), !word.hasSuffix("ss"), word.count > 3 {
            return String(word.dropLast())
        }
        return word
    }
}
