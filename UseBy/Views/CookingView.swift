import SwiftUI
import UIKit

/// Mohd Ramzan - 11/30/2026

/// Step-by-step cooking mode: one step per screen, Back and Next buttons, a
/// progress bar, and a timer for steps that have a time. After the last step
/// it shows MarkIngredientsUsedView so the user can update their pantry.
struct CookingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: CookingViewModel

    /// Every ingredient name in the recipe, used to find pantry items at the end.
    private let ingredientNames: [String]
    private let sourceURL: URL?

    init(recipe: SpoonacularRecipeInformation) {
        _viewModel = State(initialValue: CookingViewModel(
            recipeTitle: recipe.title,
            steps: CookingStepBuilder.steps(for: recipe)
        ))
        ingredientNames = (recipe.extendedIngredients ?? []).map(\.name)
        sourceURL = recipe.sourceUrl
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isFinished {
                    MarkIngredientsUsedView(
                        recipeTitle: viewModel.recipeTitle,
                        ingredientNames: ingredientNames,
                        onDone: { dismiss() }
                    )
                } else if let step = viewModel.currentStep {
                    stepContent(step)
                } else {
                    noStepsContent
                }
            }
            // Puts the off-white color behind the whole screen.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.cozyCream)
            .navigationTitle(viewModel.recipeTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                    .accessibilityIdentifier("closeCookingButton")
                }
            }
        }
        .tint(.cozyBrown)
        .preferredColorScheme(.light)
        // Keeps the screen on while cooking, so it doesn't lock mid-recipe.
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            viewModel.pauseTimer()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        // Vibrates when a timer reaches zero.
        .sensoryFeedback(.success, trigger: viewModel.isTimerDone) { _, isDone in
            isDone
        }
    }

    private func stepContent(_ step: CookingStep) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Step \(step.number) of \(viewModel.steps.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                ProgressView(value: viewModel.progress)
                    .tint(Color.cozyBrown)
            }

            // Long steps scroll instead of pushing the buttons off screen.
            ScrollView {
                Text(step.text)
                    .font(.title2)
                    .foregroundStyle(Color.cozyBrown)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if viewModel.remainingSeconds != nil {
                timerCard
            }

            navigationButtons
        }
        .padding(20)
    }

    private var timerCard: some View {
        VStack(spacing: 12) {
            Text(viewModel.isTimerDone ? "Time's up!" : (viewModel.formattedRemaining ?? ""))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(viewModel.isTimerDone ? Color.paletteRed : Color.cozyBrown)
                .accessibilityIdentifier("timerLabel")

            HStack(spacing: 12) {
                if viewModel.isTimerRunning {
                    Button("Pause") {
                        viewModel.pauseTimer()
                    }
                    .buttonStyle(.bordered)
                } else if !viewModel.isTimerDone {
                    Button(viewModel.isTimerPaused ? "Resume" : "Start Timer") {
                        viewModel.startTimer()
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("startTimerButton")
                }

                Button("Reset") {
                    viewModel.resetTimer()
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color.cozyCard, in: RoundedRectangle(cornerRadius: 20))
    }

    private var navigationButtons: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.goToPreviousStep()
            } label: {
                Text("Back")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.isFirstStep)

            Button {
                viewModel.goToNextStep()
            } label: {
                Text(viewModel.isLastStep ? "Finish" : "Next Step")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("nextStepButton")
        }
    }

    /// Shown when Spoonacular has no instructions at all for the recipe.
    private var noStepsContent: some View {
        VStack(spacing: 16) {
            ContentUnavailableView(
                "No Step-by-Step Instructions",
                systemImage: "list.number",
                description: Text("Spoonacular doesn't have steps for this recipe.")
            )
            if let sourceURL {
                Link("Open the original recipe", destination: sourceURL)
            }
            Button("I'm Done Cooking") {
                viewModel.finishCooking()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(20)
    }
}
