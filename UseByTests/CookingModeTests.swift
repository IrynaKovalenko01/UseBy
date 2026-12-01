// Mohd Ramzan
// Tests for cooking mode: turning Spoonacular instructions into steps, and
// moving through steps with a timer. A fake clock controls time, so the
// timer tests run instantly.

import Testing
import Foundation
@testable import UseBy

/// Decodes recipe details the same way the app does.
@MainActor
private func makeRecipeInformation(_ json: String) throws -> SpoonacularRecipeInformation {
    try JSONDecoder().decode(SpoonacularRecipeInformation.self, from: Data(json.utf8))
}

@MainActor
@Suite("Building cooking steps")
struct CookingStepBuilderTests {

    @Test func usesAnalyzedStepsAndTheirLengths() throws {
        let recipe = try makeRecipeInformation(#"""
        {"id":1,"title":"Pasta","instructions":"Ignored when steps exist.",
         "analyzedInstructions":[{"name":"","steps":[
            {"number":1,"step":"Boil a pot of water.","length":null},
            {"number":2,"step":"Cook the pasta.","length":{"number":10,"unit":"minutes"}}
         ]}]}
        """#)

        let steps = CookingStepBuilder.steps(for: recipe)

        #expect(steps.count == 2)
        #expect(steps[0].text == "Boil a pot of water.")
        #expect(steps[0].timerSeconds == nil)
        #expect(steps[1].timerSeconds == 600)
    }

    @Test func numbersStepsAcrossNamedGroups() throws {
        let recipe = try makeRecipeInformation(#"""
        {"id":2,"title":"Tacos","analyzedInstructions":[
            {"name":"","steps":[{"number":1,"step":"Cook the beef."}]},
            {"name":"For the salsa","steps":[{"number":1,"step":"Chop the tomatoes."}]}
        ]}
        """#)

        let steps = CookingStepBuilder.steps(for: recipe)

        #expect(steps.map(\.number) == [1, 2])
        #expect(steps[1].text == "For the salsa: Chop the tomatoes.")
    }

    @Test func findsTimeInTheTextWhenSpoonacularHasNoLength() throws {
        let recipe = try makeRecipeInformation(#"""
        {"id":3,"title":"Bread","analyzedInstructions":[{"name":"","steps":[
            {"number":1,"step":"Bake for 20 minutes."}
        ]}]}
        """#)

        #expect(CookingStepBuilder.steps(for: recipe).first?.timerSeconds == 1200)
    }

    @Test func fallsBackToHTMLListItems() {
        let steps = CookingStepBuilder.steps(
            analyzed: [],
            plainText: "<ol><li>Preheat the oven.</li><li>Bake for 20 minutes.</li></ol>"
        )

        #expect(steps.map(\.text) == ["Preheat the oven.", "Bake for 20 minutes."])
        #expect(steps[1].timerSeconds == 1200)
    }

    @Test func fallsBackToSentences() {
        let steps = CookingStepBuilder.steps(
            analyzed: nil,
            plainText: "Chop the onion. Fry it for 5 mins. Serve hot!"
        )

        #expect(steps.map(\.text) == ["Chop the onion.", "Fry it for 5 mins.", "Serve hot!"])
        #expect(steps[1].timerSeconds == 300)
    }

    @Test func removesStepNumbersFromPlainText() {
        let steps = CookingStepBuilder.steps(analyzed: nil, plainText: "1. Mix the flour. 2. Add the eggs.")

        #expect(steps.map(\.text) == ["Mix the flour.", "Add the eggs."])
    }

    @Test func cleansHTMLEntities() {
        #expect(CookingStepBuilder.clean("Add salt &amp; pepper.") == "Add salt & pepper.")
    }

    @Test func noInstructionsMeansNoSteps() {
        #expect(CookingStepBuilder.steps(analyzed: nil, plainText: nil).isEmpty)
        #expect(CookingStepBuilder.steps(analyzed: [], plainText: "   ").isEmpty)
    }

    @Test func readsTimesInDifferentFormats() {
        #expect(CookingStepBuilder.timerSeconds(in: "Simmer for 10-15 minutes.") == 600)
        #expect(CookingStepBuilder.timerSeconds(in: "Roast for 1.5 hours.") == 5400)
        #expect(CookingStepBuilder.timerSeconds(in: "Rest 30 seconds.") == 30)
        #expect(CookingStepBuilder.timerSeconds(in: "Preheat the oven to 350 degrees.") == nil)
        #expect(CookingStepBuilder.timerSeconds(in: "Add 2 minced garlic cloves.") == nil)
    }
}

@MainActor
@Suite("Cooking mode steps and timer")
struct CookingViewModelTests {

    /// A clock the test moves forward by hand.
    private final class FakeClock {
        var current = Date(timeIntervalSince1970: 1_000_000)
    }

    private let threeSteps = [
        CookingStep(number: 1, text: "Chop.", timerSeconds: nil),
        CookingStep(number: 2, text: "Simmer.", timerSeconds: 120),
        CookingStep(number: 3, text: "Serve.", timerSeconds: nil)
    ]

    @Test func movesForwardAndBackThroughSteps() {
        let viewModel = CookingViewModel(recipeTitle: "Soup", steps: threeSteps)

        viewModel.goToPreviousStep()
        #expect(viewModel.currentIndex == 0)

        viewModel.goToNextStep()
        viewModel.goToNextStep()
        #expect(viewModel.currentStep?.text == "Serve.")
        #expect(viewModel.isLastStep)
        #expect(!viewModel.isFinished)

        viewModel.goToPreviousStep()
        #expect(viewModel.currentStep?.text == "Simmer.")
    }

    @Test func nextOnTheLastStepFinishes() {
        let viewModel = CookingViewModel(recipeTitle: "Soup", steps: threeSteps)

        viewModel.goToNextStep()
        viewModel.goToNextStep()
        viewModel.goToNextStep()

        #expect(viewModel.isFinished)
    }

    @Test func timerCountsDownPausesAndFinishes() {
        let clock = FakeClock()
        let viewModel = CookingViewModel(recipeTitle: "Soup", steps: threeSteps, now: { clock.current })

        #expect(viewModel.remainingSeconds == nil)
        viewModel.goToNextStep()
        #expect(viewModel.remainingSeconds == 120)
        #expect(viewModel.formattedRemaining == "2:00")

        viewModel.startTimer()
        clock.current += 30
        viewModel.tick()
        #expect(viewModel.remainingSeconds == 90)

        // Time passing while paused doesn't count.
        viewModel.pauseTimer()
        clock.current += 100
        viewModel.tick()
        #expect(viewModel.remainingSeconds == 90)
        #expect(viewModel.isTimerPaused)

        viewModel.startTimer()
        clock.current += 90
        viewModel.tick()
        #expect(viewModel.remainingSeconds == 0)
        #expect(viewModel.isTimerDone)
        #expect(!viewModel.isTimerRunning)
    }

    @Test func changingStepResetsTheTimer() {
        let clock = FakeClock()
        let viewModel = CookingViewModel(recipeTitle: "Soup", steps: threeSteps, now: { clock.current })

        viewModel.goToNextStep()
        viewModel.startTimer()
        clock.current += 60
        viewModel.tick()

        viewModel.goToNextStep()
        #expect(viewModel.remainingSeconds == nil)
        #expect(!viewModel.isTimerRunning)

        viewModel.goToPreviousStep()
        #expect(viewModel.remainingSeconds == 120)
    }

    @Test func emptyRecipeCanStillFinish() {
        let viewModel = CookingViewModel(recipeTitle: "Mystery", steps: [])

        #expect(viewModel.currentStep == nil)
        viewModel.finishCooking()
        #expect(viewModel.isFinished)
    }
}
