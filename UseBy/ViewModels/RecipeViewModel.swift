import Foundation
import Observation

/// Mohd Ramzan - 11/30/2026

/// Loads recipe suggestions for the Cook tab and ranks them so recipes that
/// use soon-to-expire food come first.
@MainActor
@Observable
final class RecipeViewModel {
    /// Sends ingredient names to a recipe service and returns its results.
    /// Tests pass a fake one so they never touch the network.
    typealias RecipeFetcher = ([String]) async throws -> [SpoonacularRecipe]

    private(set) var rankedRecipes: [RankedRecipe] = []
    /// The pantry names that were sent to Spoonacular, shown in the list header.
    private(set) var queriedIngredients: [String] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// False until the first load finishes, so the screen can show a spinner
    /// instead of an empty state on first appearance.
    private(set) var hasLoaded = false

    private let fetchRecipes: RecipeFetcher

    init(fetchRecipes: RecipeFetcher? = nil) {
        self.fetchRecipes = fetchRecipes ?? { ingredients in
            // Ask for 20 so the ranker has enough results to reorder.
            try await SpoonacularAPI().recipesByIngredients(ingredients, number: 20)
        }
    }

    /// Fetches recipes for the soonest-expiring pantry items and ranks them.
    func load(pantry: [PantryIngredient]) async {
        defer { hasLoaded = true }

        let query = RecipeRanker.queryIngredients(from: pantry)
        queriedIngredients = query

        // Nothing usable (empty pantry or everything expired): skip the API call.
        guard !query.isEmpty else {
            rankedRecipes = []
            errorMessage = nil
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let recipes = try await fetchRecipes(query)
            rankedRecipes = RecipeRanker.rank(recipes, pantry: pantry)
        } catch {
            // A newer load replaced this one (the pantry changed), so this
            // failure is not worth showing.
            guard !Task.isCancelled else { return }
            rankedRecipes = []
            errorMessage = "Couldn't load recipes. Check your internet connection and make sure the Spoonacular API key is set."
        }
    }
}
