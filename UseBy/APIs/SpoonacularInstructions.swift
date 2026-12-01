import Foundation

/// Mohd Ramzan - 11/30/2026

/// Spoonacular's "analyzedInstructions" field splits a recipe into numbered
/// steps. These types live in their own file so Spoonacular.swift only needed
/// one new line, which keeps merges with other branches simple.

/// One group of steps. Most recipes have a single unnamed group; some are
/// split into named parts such as "For the sauce".
struct SpoonacularInstructionBlock: Decodable {
    let name: String?
    let steps: [SpoonacularInstructionStep]?
}

/// One numbered step. `length` is set when Spoonacular knows how long the
/// step takes, and cooking mode turns it into a timer.
struct SpoonacularInstructionStep: Decodable {
    let number: Int?
    let step: String
    let length: SpoonacularStepLength?
}

/// How long a step takes, for example 15 "minutes".
struct SpoonacularStepLength: Decodable {
    let number: Double
    let unit: String
}
