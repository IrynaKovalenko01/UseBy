// Mohd Ramzan
// Tests for marking pantry items as used after cooking, using an in-memory
// SwiftData store so nothing touches disk.

import Testing
import Foundation
import SwiftData
@testable import UseBy

@MainActor
@Suite("Marking ingredients as used")
struct PantryUsageTests {

    /// Holds the container so it stays alive for the whole test.
    private struct Store {
        let container: ModelContainer
        let context: ModelContext
    }

    private func makeStore() throws -> Store {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: PantryItem.self, configurations: config)
        return Store(container: container, context: ModelContext(container))
    }

    private func makeItem(_ name: String, quantity: Int) -> PantryItem {
        PantryItem(
            name: name,
            category: "Other",
            storage: .fridge,
            quantity: quantity,
            expiryDate: Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now
        )
    }

    private func savedItems(in context: ModelContext) throws -> [PantryItem] {
        try context.save()
        return try context.fetch(FetchDescriptor<PantryItem>())
    }

    @Test func usingSomeLowersTheQuantity() throws {
        let store = try makeStore()
        let eggs = makeItem("Eggs", quantity: 3)
        store.context.insert(eggs)

        let outcome = PantryUsage.markUsed(eggs, amount: 1, in: store.context)

        #expect(outcome == .reduced(remaining: 2))
        let items = try savedItems(in: store.context)
        #expect(items.count == 1)
        #expect(items.first?.quantity == 2)
    }

    @Test func usingAllRemovesTheItem() throws {
        let store = try makeStore()
        let milk = makeItem("Milk", quantity: 2)
        store.context.insert(milk)

        let outcome = PantryUsage.markUsed(milk, amount: 2, in: store.context)

        #expect(outcome == .removed)
        #expect(try savedItems(in: store.context).isEmpty)
    }

    @Test func usingMoreThanYouHaveStillJustRemovesIt() throws {
        let store = try makeStore()
        let butter = makeItem("Butter", quantity: 1)
        store.context.insert(butter)

        #expect(PantryUsage.markUsed(butter, amount: 5, in: store.context) == .removed)
        #expect(try savedItems(in: store.context).isEmpty)
    }

    @Test func usingNothingChangesNothing() throws {
        let store = try makeStore()
        let rice = makeItem("Rice", quantity: 2)
        store.context.insert(rice)

        #expect(PantryUsage.markUsed(rice, amount: 0, in: store.context) == .unchanged)
        #expect(try savedItems(in: store.context).first?.quantity == 2)
    }

    @Test func findsOnlyPantryItemsTheRecipeUses() {
        let pantry = [
            makeItem("Eggs", quantity: 6),
            makeItem("Milk", quantity: 1),
            makeItem("Rice", quantity: 1)
        ]

        let used = PantryUsage.pantryItems(usedBy: ["egg", "whole milk", "flour"], from: pantry)

        #expect(used.map(\.name) == ["Eggs", "Milk"])
    }
}
