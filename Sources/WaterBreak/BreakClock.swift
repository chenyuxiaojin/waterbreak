import Foundation

/// Pure clock; monotonic seconds are injected so sleep and event ordering can be tested.
struct BreakClock {
    enum Phase { case working, resting }
    private(set) var phase: Phase = .working
    private(set) var workElapsed: TimeInterval = 0
    private(set) var restRemaining: TimeInterval = 0
    private(set) var lastTime: TimeInterval?
    var screenAwake = true
    var unlocked = true
    var consoleActive = true
    var systemAwake = true
    var manuallyPaused = false
    var running: Bool { screenAwake && unlocked && consoleActive && systemAwake && !manuallyPaused }
    let workDuration: TimeInterval
    let restDuration: TimeInterval

    init(workDuration: TimeInterval = 1200, restDuration: TimeInterval = 120) {
        self.workDuration = workDuration
        self.restDuration = restDuration
    }

    mutating func advance(to now: TimeInterval) {
        let delta = max(0, now - (lastTime ?? now))
        lastTime = now
        guard running else { return }
        switch phase {
        case .working:
            workElapsed += delta
            if workElapsed >= workDuration { startRest(at: now) }
        case .resting:
            restRemaining = max(0, restRemaining - delta)
            if restRemaining == 0 { finishRest(at: now) }
        }
    }

    mutating func startRest(at now: TimeInterval) {
        phase = .resting
        workElapsed = 0
        restRemaining = restDuration
        lastTime = now
    }

    mutating func finishRest(at now: TimeInterval) {
        phase = .working
        workElapsed = 0
        restRemaining = 0
        lastTime = now
    }
}
