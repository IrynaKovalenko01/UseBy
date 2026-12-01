import Foundation
import SwiftData

/// Mohd Ramzan - 11/30/2026

/// Updates the pantry after the user cooks something.
enum PantryUsage {
    /// What happened to a pantry item after marking some of it as used.
    enum Outcome: Equatable {
        /// Some is left; the item stays in the pantry.
        case reduced(remaining: Int)
        /// None is left; the item was deleted.
        case removed
        /// Nothing was used, so nothing changed.
        case unchanged
    }

    /// Lowers the item's quantity by `amount` and deletes it when none is
    /// left. The caller saves the context, so several items can be updated
    /// and then saved (or rolled back) together.
    @discardableResult
    static func markUsed(_ item: PantryItem, amount: Int, in context: ModelContext) -> Outcome {
        guard amount > 0 else { return .unchanged }

        if amount >= item.quantity {
            context.delete(item)
            return .removed
        }

        item.quantity -= amount
        return .reduced(remaining: item.quantity)
    }

    /// The pantry items that match any of a recipe's ingredient names, using
    /// the same name matching as the recipe ranker.
    static func pantryItems(usedBy ingredientNames: [String], from pantry: [PantryItem]) -> [PantryItem] {
        pantry.filter { item in
            ingredientNames.contains { RecipeRanker.isMatch(ingredient: $0, pantryName: item.name) }
        }
    }
}
