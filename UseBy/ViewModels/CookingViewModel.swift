import Foundation
import Observation

/// Mohd Ramzan - 11/30/2026

/// Keeps track of which step the user is on and runs the step timer.
///
/// The timer stores the time it should end instead of counting down one
/// second at a time. If the app is in the background for a while, the
/// remaining time is still correct when the user comes back.
@MainActor
@Observable
final class CookingViewModel {
    let recipeTitle: String
    let steps: [CookingStep]

    private(set) var currentIndex = 0
    /// True after the last step, when the "mark as used" screen should show.
    private(set) var isFinished = false
    /// Seconds left on the current step's timer, or nil if the step isn't timed.
    private(set) var remainingSeconds: Int?
    private(set) var isTimerRunning = false

    @ObservationIgnored private var timerEndDate: Date?
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    /// Returns the current time. Tests pass a fake clock to control time.
    private let now: () -> Date

    init(recipeTitle: String, steps: [CookingStep], now: @escaping () -> Date = { Date() }) {
        self.recipeTitle = recipeTitle
        self.steps = steps
        self.now = now
        self.remainingSeconds = steps.first?.timerSeconds
    }

    // MARK: - Steps

    var currentStep: CookingStep? {
        steps.indices.contains(currentIndex) ? steps[currentIndex] : nil
    }

    var isFirstStep: Bool { currentIndex == 0 }
    var isLastStep: Bool { currentIndex >= steps.count - 1 }

    /// From 0 to 1, for the progress bar.
    var progress: Double {
        steps.isEmpty ? 1 : Double(currentIndex + 1) / Double(steps.count)
    }

    /// Goes to the next step, or finishes after the last one.
    func goToNextStep() {
        if isLastStep {
            finishCooking()
            return
        }
        currentIndex += 1
        resetTimer()
    }

    func goToPreviousStep() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
        resetTimer()
    }

    /// Ends cooking mode, including for recipes that have no steps.
    func finishCooking() {
        stopTimer()
        isFinished = true
    }

    // MARK: - Timer

    var isTimerDone: Bool { remainingSeconds == 0 }

    /// True when the timer has been started and paused partway through.
    var isTimerPaused: Bool {
        !isTimerRunning && remainingSeconds != nil && remainingSeconds != currentStep?.timerSeconds && !isTimerDone
    }

    /// The remaining time as "4:05" or "1:02:30".
    var formattedRemaining: String? {
        guard let remainingSeconds else { return nil }
        let hours = remainingSeconds / 3600
        let minutes = (remainingSeconds % 3600) / 60
        let seconds = remainingSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    func startTimer() {
        guard !isTimerRunning, let remaining = remainingSeconds, remaining > 0 else { return }
        timerEndDate = now().addingTimeInterval(TimeInterval(remaining))
        isTimerRunning = true

        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard let self, self.isTimerRunning else { return }
                self.tick()
            }
        }
    }

    func pauseTimer() {
        guard isTimerRunning else { return }
        tick()
        stopTimer()
    }

    /// Puts the current step's full time back on the timer.
    func resetTimer() {
        stopTimer()
        remainingSeconds = currentStep?.timerSeconds
    }

    /// Updates the remaining time. Called by the timer task a few times a
    /// second; tests call it directly after moving the fake clock.
    func tick() {
        guard isTimerRunning, let end = timerEndDate else { return }
        let left = max(0, Int(ceil(end.timeIntervalSince(now()))))
        remainingSeconds = left
        if left == 0 {
            stopTimer()
        }
    }

    private func stopTimer() {
        isTimerRunning = false
        timerEndDate = nil
        timerTask?.cancel()
        timerTask = nil
    }
}
