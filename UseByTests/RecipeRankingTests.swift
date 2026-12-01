// Mohd Ramzan
// Tests for ranking Cook tab recipes by how soon their ingredients expire.
// Recipes are built by decoding Spoonacular-style JSON, the same way the app
// gets them, so no network or API key is needed.

import Testing
import Foundation
@testable import UseBy

/// A pantry ingredient that expires `daysLeft` days from today. Urgency comes
/// from a real PantryItem so these tests follow the app's color cutoffs.
@MainActor
private func makePantryIngredient(_ name: String, daysLeft: Int) -> PantryIngredient {
    let expiry = Calendar.current.date(byAdding: .day, value: daysLeft, to: .now) ?? .now
    let item = PantryItem(
        name: name,
        category: "Other",
        storage: .fridge,
        quantity: 1,
        expiryDate: expiry
    )
    return PantryIngredient(item: item)
}

/// A findByIngredients result that uses the given ingredient names.
@MainActor
private func makeRecipe(
    id: Int,
    title: String,
    used: [String],
    missed: Int = 0
) throws -> SpoonacularRecipe {
    let usedJSON = used.map { #"{"name":"\#($0)"}"# }.joined(separator: ",")
    let json = #"""
    {"id":\#(id),"title":"\#(title)","usedIngredientCount":\#(used.count),"missedIngredientCount":\#(missed),"usedIngredients":[\#(usedJSON)]}
    """#
    return try JSONDecoder().decode(SpoonacularRecipe.self, from: Data(json.utf8))
}

@MainActor
@Suite("Recipe ranking by urgency")
struct RecipeRankingTests {

    // Matching names

    @Test func matchesIgnoringCaseAndPlurals() {
        #expect(RecipeRanker.isMatch(ingredient: "eggs", pantryName: "Egg"))
        #expect(RecipeRanker.isMatch(ingredient: "tomato", pantryName: "Tomatoes"))
        #expect(RecipeRanker.isMatch(ingredient: "berries", pantryName: "Berry"))
    }

    @Test func matchesWhenOneNameIsMoreSpecific() {
        #expect(RecipeRanker.isMatch(ingredient: "baby spinach", pantryName: "Organic Baby Spinach"))
        #expect(RecipeRanker.isMatch(ingredient: "whole milk", pantryName: "Milk"))
    }

    @Test func doesNotMatchDifferentFoods() {
        #expect(!RecipeRanker.isMatch(ingredient: "buttermilk", pantryName: "Milk"))
        #expect(!RecipeRanker.isMatch(ingredient: "chicken", pantryName: "Beef"))
        #expect(!RecipeRanker.isMatch(ingredient: "", pantryName: "Milk"))
    }

    // Choosing what to send to Spoonacular

    @Test func queryUsesSoonestItemsAndSkipsExpired() {
        let pantry = [
            makePantryIngredient("Rice", daysLeft: 30),
            makePantryIngredient("Spinach", daysLeft: 1),
            makePantryIngredient("Milk", daysLeft: -2),
            makePantryIngredient("Chicken", daysLeft: 0)
        ]
        #expect(RecipeRanker.queryIngredients(from: pantry) == ["Chicken", "Spinach", "Rice"])
    }

    @Test func queryRemovesDuplicateNames() {
        let pantry = [
            makePantryIngredient("Spinach", daysLeft: 1),
            makePantryIngredient("spinach", daysLeft: 5)
        ]
        #expect(RecipeRanker.queryIngredients(from: pantry) == ["Spinach"])
    }

    @Test func queryStopsAtTheLimit() {
        let pantry = (1...12).map { makePantryIngredient("Item \($0)", daysLeft: $0) }
        #expect(RecipeRanker.queryIngredients(from: pantry).count == RecipeRanker.maxQueryIngredients)
    }

    // Ranking

    @Test func urgentIngredientBeatsSeveralSafeOnes() throws {
        let pantry = [
            makePantryIngredient("Chicken", daysLeft: 1),
            makePantryIngredient("Rice", daysLeft: 30),
            makePantryIngredient("Pasta", daysLeft: 60),
            makePantryIngredient("Beans", daysLeft: 90)
        ]
        let safeRecipe = try makeRecipe(id: 1, title: "Pantry Bowl", used: ["rice", "pasta", "beans"])
        let urgentRecipe = try makeRecipe(id: 2, title: "Chicken Soup", used: ["chicken"])

        let ranked = RecipeRanker.rank([safeRecipe, urgentRecipe], pantry: pantry)

        #expect(ranked.map(\.id) == [2, 1])
        #expect(ranked[0].score == 5)
        #expect(ranked[1].score == 3)
    }

    @Test func fewerMissingIngredientsBreaksATie() throws {
        let pantry = [makePantryIngredient("Chicken", daysLeft: 1)]
        let manyMissing = try makeRecipe(id: 1, title: "A", used: ["chicken"], missed: 6)
        let fewMissing = try makeRecipe(id: 2, title: "B", used: ["chicken"], missed: 1)

        let ranked = RecipeRanker.rank([manyMissing, fewMissing], pantry: pantry)

        #expect(ranked.map(\.id) == [2, 1])
    }

    @Test func expiredItemsAreNotCounted() throws {
        let pantry = [makePantryIngredient("Milk", daysLeft: -1)]
        let recipe = try makeRecipe(id: 1, title: "Pancakes", used: ["milk"])

        let ranked = RecipeRanker.rank([recipe], pantry: pantry)

        #expect(ranked[0].score == 0)
        #expect(ranked[0].matches.isEmpty)
    }

    @Test func matchesAreListedSoonestFirst() throws {
        let pantry = [
            makePantryIngredient("Rice", daysLeft: 30),
            makePantryIngredient("Spinach", daysLeft: 2),
            makePantryIngredient("Chicken", daysLeft: 0)
        ]
        let recipe = try makeRecipe(id: 1, title: "Stir Fry", used: ["rice", "chicken breast", "spinach"])

        let ranked = RecipeRanker.rank([recipe], pantry: pantry)

        #expect(ranked[0].matches.map(\.name) == ["Chicken", "Spinach", "Rice"])
    }
}

@MainActor
@Suite("Cook tab view model")
struct RecipeViewModelTests {

    private struct FakeNetworkError: Error {}

    /// Remembers what the view model asked the fake recipe service for.
    private final class FetchRecorder {
        var queries: [[String]] = []
    }

    @Test func loadSendsSoonestItemsAndRanksResults() async throws {
        let recorder = FetchRecorder()
        let safeRecipe = try makeRecipe(id: 1, title: "Rice Bowl", used: ["rice"])
        let urgentRecipe = try makeRecipe(id: 2, title: "Spinach Omelet", used: ["spinach"])
        let viewModel = RecipeViewModel { ingredients in
            recorder.queries.append(ingredients)
            return [safeRecipe, urgentRecipe]
        }
        let pantry = [
            makePantryIngredient("Rice", daysLeft: 30),
            makePantryIngredient("Spinach", daysLeft: 1)
        ]

        await viewModel.load(pantry: pantry)

        #expect(recorder.queries == [["Spinach", "Rice"]])
        #expect(viewModel.rankedRecipes.map(\.id) == [2, 1])
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.hasLoaded)
    }

    @Test func failedRequestShowsAnErrorInsteadOfCrashing() async {
        let viewModel = RecipeViewModel { _ in throw FakeNetworkError() }

        await viewModel.load(pantry: [makePantryIngredient("Spinach", daysLeft: 1)])

        #expect(viewModel.rankedRecipes.isEmpty)
        #expect(viewModel.errorMessage != nil)
        #expect(!viewModel.isLoading)
    }

    @Test func emptyOrExpiredPantryDoesNotCallTheAPI() async {
        let recorder = FetchRecorder()
        let viewModel = RecipeViewModel { ingredients in
            recorder.queries.append(ingredients)
            return []
        }

        await viewModel.load(pantry: [])
        await viewModel.load(pantry: [makePantryIngredient("Milk", daysLeft: -3)])

        #expect(recorder.queries.isEmpty)
        #expect(viewModel.queriedIngredients.isEmpty)
    }
}
