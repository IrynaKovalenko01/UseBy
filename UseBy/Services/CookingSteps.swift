import Foundation

/// Mohd Ramzan - 11/30/2026

/// One screen in cooking mode.
struct CookingStep: Identifiable, Equatable {
    let number: Int
    let text: String
    /// Length of this step's timer in seconds, or nil if the step isn't timed.
    let timerSeconds: Int?

    var id: Int { number }
}

/// Turns Spoonacular instructions into numbered cooking steps.
enum CookingStepBuilder {

    static func steps(for recipe: SpoonacularRecipeInformation) -> [CookingStep] {
        steps(analyzed: recipe.analyzedInstructions, plainText: recipe.instructions)
    }

    /// Uses Spoonacular's analyzed steps when there are any. Otherwise splits
    /// the plain instructions (which are often HTML) into steps.
    static func steps(analyzed: [SpoonacularInstructionBlock]?, plainText: String?) -> [CookingStep] {
        let analyzedSteps = stepsFromAnalyzed(analyzed ?? [])
        if !analyzedSteps.isEmpty {
            return analyzedSteps
        }
        return stepsFromPlainText(plainText ?? "")
    }

    /// Finds a time such as "20 minutes", "1.5 hours" or "10-15 mins" in a
    /// step. For a range it uses the lower number, so the cook checks early
    /// instead of late.
    static func timerSeconds(in text: String) -> Int? {
        let pattern = #"(\d+(?:\.\d+)?)\s*(?:(?:-|\x{2013}|to)\s*\d+(?:\.\d+)?\s*)?(seconds?|secs?|minutes?|mins?|hours?|hrs?)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let amountRange = Range(match.range(at: 1), in: text),
              let unitRange = Range(match.range(at: 2), in: text),
              let amount = Double(text[amountRange]) else {
            return nil
        }
        return durationInSeconds(amount: amount, unit: String(text[unitRange]))
    }

    /// Converts an amount and unit such as (15, "minutes") to seconds.
    static func durationInSeconds(amount: Double, unit: String) -> Int? {
        let lowercased = unit.lowercased()
        let multiplier: Double
        if lowercased.hasPrefix("sec") {
            multiplier = 1
        } else if lowercased.hasPrefix("min") {
            multiplier = 60
        } else if lowercased.hasPrefix("h") {
            multiplier = 3600
        } else {
            return nil
        }
        let total = Int((amount * multiplier).rounded())
        return total > 0 ? total : nil
    }

    /// Removes HTML tags and common HTML entities such as &amp;.
    /// With `keepLineBreaks`, line breaks and list items become new lines.
    static func clean(_ html: String, keepLineBreaks: Bool = false) -> String {
        var text = html
        if keepLineBreaks {
            text = text.replacingOccurrences(
                of: #"<\s*(br|/p|/li|/ol|/ul)\s*/?\s*>"#,
                with: "\n",
                options: [.regularExpression, .caseInsensitive]
            )
        }
        text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)

        let entities: [(String, String)] = [
            ("&nbsp;", " "), ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"),
            ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")
        ]
        for (entity, value) in entities {
            text = text.replacingOccurrences(of: entity, with: value)
        }

        // Collapse repeated spaces but keep line breaks.
        text = text.replacingOccurrences(of: #"[ \t]+"#, with: " ", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Private helpers

    private static func stepsFromAnalyzed(_ blocks: [SpoonacularInstructionBlock]) -> [CookingStep] {
        var result: [CookingStep] = []
        for block in blocks {
            let blockName = block.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            for step in block.steps ?? [] {
                let text = clean(step.step)
                guard !text.isEmpty else { continue }

                // Named groups get a prefix, like "For the sauce: Whisk...".
                let shownText = blockName.isEmpty ? text : "\(blockName): \(text)"

                // Spoonacular's own length wins; otherwise look for a time in the text.
                let timer = step.length.flatMap { durationInSeconds(amount: $0.number, unit: $0.unit) }
                    ?? timerSeconds(in: text)

                // Renumber so steps from several groups count 1, 2, 3...
                result.append(CookingStep(number: result.count + 1, text: shownText, timerSeconds: timer))
            }
        }
        return result
    }

    private static func stepsFromPlainText(_ text: String) -> [CookingStep] {
        let pieces: [String]
        let listItems = captures(of: #"<li[^>]*>(.*?)</li>"#, in: text)
        if !listItems.isEmpty {
            // HTML list: each <li> is already one step.
            pieces = listItems.map { clean($0) }
        } else {
            // Plain paragraphs: split by line, then by sentence.
            pieces = clean(text, keepLineBreaks: true)
                .components(separatedBy: .newlines)
                .flatMap { sentences(in: $0) }
        }

        let usable = pieces
            .map { removeLeadingNumber($0) }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            // Drops leftovers such as "2." that have no words in them.
            .filter { $0.rangeOfCharacter(from: .letters) != nil }

        return usable.enumerated().map { index, stepText in
            CookingStep(number: index + 1, text: stepText, timerSeconds: timerSeconds(in: stepText))
        }
    }

    /// Splits at the end of a sentence when the next one starts with a
    /// capital letter or a number, so "e.g. salt" stays together.
    private static func sentences(in line: String) -> [String] {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        guard let regex = try? NSRegularExpression(pattern: #"(?<=[.!?])\s+(?=[A-Z0-9])"#) else {
            return [trimmed]
        }
        let marked = regex.stringByReplacingMatches(
            in: trimmed,
            range: NSRange(trimmed.startIndex..., in: trimmed),
            withTemplate: "\n"
        )
        return marked.components(separatedBy: "\n")
    }

    /// Removes numbering such as "1. " or "Step 2: " from the start of a step.
    private static func removeLeadingNumber(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"^\s*(step\s*)?\d+\s*[.):]\s*"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )
    }

    /// Returns the first capture group of every match of `pattern`.
    private static func captures(of pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(
            pattern: pattern,
            options: [.caseInsensitive, .dotMatchesLineSeparators]
        ) else {
            return []
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { match in
            Range(match.range(at: 1), in: text).map { String(text[$0]) }
        }
    }
}
