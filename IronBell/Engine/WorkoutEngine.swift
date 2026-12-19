import Foundation
import Observation

struct PartResult: Identifiable, Codable {
    var id = UUID()
    let title: String
    let formatName: String
    let scoreText: String
    /// Comparable score: rounds*1000+reps for AMRAP (higher is better), seconds for For Time (lower is better).
    let scoreValue: Double?
    let scoreIsTime: Bool
    let duration: TimeInterval
    let reps: Int
    let volumeKg: Double
    let scored: Bool
    let completed: Bool
    let metMinutes: Double
}

struct WorkoutResult {
    let workout: ResolvedWorkout
    let parts: [PartResult]
    let startedAt: Date
    let bodyMassKg: Double?

    var metMinutes: Double { parts.reduce(0) { $0 + $1.metMinutes } }
    var estimatedActiveKcal: Double {
        CalorieEstimator.kilocalories(metMinutes: metMinutes, bodyMassKg: bodyMassKg)
    }

    var duration: TimeInterval { parts.reduce(0) { $0 + $1.duration } }
    var reps: Int { parts.reduce(0) { $0 + $1.reps } }
    var volumeKg: Double { parts.reduce(0) { $0 + $1.volumeKg } }

    /// The headline score: the first scored part that produced a comparable value.
    var mainPart: PartResult? {
        parts.first(where: { $0.scored && $0.scoreValue != nil })
            ?? parts.first(where: { $0.scoreValue != nil })
            ?? parts.last
    }
}

/// Drives a workout: builds a timeline of steps for each part and runs the clock.
/// Time is derived from wall-clock dates, so it stays correct if the app is briefly backgrounded.
@Observable
final class WorkoutEngine {
    enum Phase: String, Equatable, Codable {
        case ready, countdown, running, paused, partComplete, finished
    }

    /// Everything needed to rebuild the engine after the app is closed mid-workout.
    struct State: Codable {
        var phase: Phase
        var partIndex: Int
        var stepIndex: Int
        var partElapsed: TimeInterval
        var stepStart: TimeInterval
        var amrapRounds: Int
        var results: [PartResult]
        var partReps: Int
        var partVolume: Double
        var roundPartialReps: Int
        var completedStepMetMinutes: Double
        var bodyMassKg: Double?
        var startedAt: Date
    }

    enum StepKind {
        case work, rest
    }

    /// Which side of the body a step works, for one-sided (unilateral) exercises.
    enum Side {
        case left, right
        /// Both sides inside one time-boxed interval (EMOM): left first, then right.
        case both

        var title: String {
            switch self {
            case .left: return "Left side"
            case .right: return "Right side"
            case .both: return "Left, then right"
            }
        }

        var spoken: String {
            switch self {
            case .left: return "left side"
            case .right: return "right side"
            case .both: return "left side first, then right"
            }
        }
    }

    struct Step: Identifiable {
        let id = UUID()
        let kind: StepKind
        let item: ResolvedItem?
        /// nil means the athlete taps Done to advance.
        let duration: TimeInterval?
        let caption: String
        /// Set for one-sided exercises.
        var side: Side? = nil
        /// A rest whose only purpose is changing to the other side of the same exercise.
        var isSideSwitch = false

        /// True when this step covers only one of the two sides.
        var isSingleSide: Bool { side == .left || side == .right }

        /// Reps performed by completing this step.
        var reps: Int {
            guard let item else { return 0 }
            return isSingleSide ? item.repCount / 2 : item.repCount
        }

        var volumeKg: Double {
            guard let item else { return 0 }
            return isSingleSide ? item.volumeKg / 2 : item.volumeKg
        }

        /// Target for this step: a split side shows the per-side amount without "/ side".
        var targetLabel: String {
            guard let item else { return "" }
            return isSingleSide ? item.target.label(perSide: false) : item.targetLabel
        }
    }

    let workout: ResolvedWorkout
    let cues = CueManager()
    private(set) var startedAt = Date()
    /// Number of work steps in each part (one round for AMRAPs), for the workout-wide counter.
    private let workCounts: [Int]

    private(set) var phase: Phase = .ready
    private(set) var partIndex = 0
    private(set) var steps: [Step] = []
    private(set) var stepIndex = 0
    private(set) var partElapsed: TimeInterval = 0
    private(set) var stepStart: TimeInterval = 0
    private(set) var countdownValue = 0
    private(set) var amrapRounds = 0
    private(set) var results: [PartResult] = []

    private var bodyMassKg: Double?
    private var completedStepMetMinutes = 0.0

    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var runStart: Date?
    @ObservationIgnored private var accumulated: TimeInterval = 0
    @ObservationIgnored private var countdownEnd: Date?
    @ObservationIgnored private var lastBeep = -1
    @ObservationIgnored private var partReps = 0
    @ObservationIgnored private var partVolume: Double = 0
    @ObservationIgnored private var roundPartialReps = 0

    init(workout: ResolvedWorkout) {
        self.workout = workout
        workCounts = workout.parts.map { Self.buildSteps(for: $0).filter { $0.kind == .work }.count }
        preparePart()
    }

    /// Rebuilds an engine from a saved session. A workout that was running comes back paused.
    convenience init(workout: ResolvedWorkout, restoring state: State) {
        self.init(workout: workout)
        partIndex = min(max(0, state.partIndex), max(0, workout.parts.count - 1))
        preparePart()
        stepIndex = min(max(0, state.stepIndex), max(0, steps.count - 1))
        partElapsed = state.partElapsed
        stepStart = min(state.stepStart, state.partElapsed)
        accumulated = state.partElapsed
        amrapRounds = state.amrapRounds
        results = state.results
        partReps = state.partReps
        partVolume = state.partVolume
        roundPartialReps = state.roundPartialReps
        completedStepMetMinutes = state.completedStepMetMinutes
        bodyMassKg = state.bodyMassKg
        startedAt = state.startedAt
        switch state.phase {
        case .running, .paused: phase = .paused
        case .countdown, .ready: phase = .ready
        case .partComplete, .finished: phase = state.phase
        }
    }

    /// A snapshot of the current progress, for resuming later.
    var state: State {
        var elapsed = partElapsed
        if let runStart { elapsed = max(elapsed, accumulated + Date().timeIntervalSince(runStart)) }
        return State(phase: phase, partIndex: partIndex, stepIndex: stepIndex, partElapsed: elapsed,
                     stepStart: stepStart, amrapRounds: amrapRounds, results: results, partReps: partReps,
                     partVolume: partVolume, roundPartialReps: roundPartialReps,
                     completedStepMetMinutes: completedStepMetMinutes, bodyMassKg: bodyMassKg, startedAt: startedAt)
    }

    /// Changes whenever the athlete reaches a new step, round, part or phase, signalling a good moment to save.
    var checkpoint: String { "\(phase.rawValue)-\(partIndex)-\(stepIndex)-\(amrapRounds)" }

    /// True once the athlete has started training (as opposed to only seeing the overview).
    var hasStarted: Bool { phase != .ready || partIndex > 0 || !results.isEmpty }

    deinit {
        ticker?.cancel()
    }

    // MARK: - Derived state

    var part: ResolvedPart { workout.parts[min(partIndex, workout.parts.count - 1)] }

    var nextPart: ResolvedPart? {
        partIndex + 1 < workout.parts.count ? workout.parts[partIndex + 1] : nil
    }

    var currentStep: Step? { steps.indices.contains(stepIndex) ? steps[stepIndex] : nil }

    var stepElapsed: TimeInterval { max(0, partElapsed - stepStart) }

    var stepRemaining: TimeInterval? {
        guard let d = currentStep?.duration else { return nil }
        return max(0, d - stepElapsed)
    }

    var partRemaining: TimeInterval? {
        guard let limit = part.format.timeLimit else { return nil }
        return max(0, limit - partElapsed)
    }

    /// The big number on screen.
    var mainClock: TimeInterval {
        switch part.format {
        case .amrap: return partRemaining ?? 0
        case .forTime: return partElapsed
        case .emom, .intervals: return stepRemaining ?? 0
        case .sets: return currentStep?.kind == .rest ? (stepRemaining ?? 0) : partElapsed
        }
    }

    var mainClockCountsDown: Bool {
        switch part.format {
        case .amrap, .emom, .intervals: return true
        case .forTime: return false
        case .sets: return currentStep?.kind == .rest
        }
    }

    var mainClockLabel: String {
        switch part.format {
        case .amrap: return "TIME LEFT"
        case .forTime(_, let cap): return "CAP \(cap):00"
        case .emom: return currentStep?.caption.uppercased() ?? "INTERVAL"
        case .intervals: return currentStep?.kind == .rest ? "REST" : "WORK"
        case .sets: return currentStep?.kind == .rest ? "REST" : "ELAPSED"
        }
    }

    var progress: Double {
        switch part.format {
        case .amrap:
            guard let limit = part.format.timeLimit, limit > 0 else { return 0 }
            return min(1, partElapsed / limit)
        case .emom, .intervals:
            let total = steps.compactMap(\.duration).reduce(0, +)
            guard total > 0 else { return 0 }
            return min(1, partElapsed / total)
        case .forTime, .sets:
            guard !steps.isEmpty else { return 0 }
            return Double(stepIndex) / Double(steps.count)
        }
    }

    /// Total exercises in the workout, counting one round of an AMRAP.
    var totalExercises: Int { workCounts.reduce(0, +) }

    /// 1-based position of the current (or, during rest, the next) exercise across the whole workout.
    var exerciseNumber: Int {
        let before = workCounts.prefix(partIndex).reduce(0, +)
        guard !steps.isEmpty else { return min(totalExercises, before) }
        let done = steps.prefix(stepIndex + 1).filter { $0.kind == .work }.count
        let resting = currentStep?.kind == .rest ? 1 : 0
        return min(totalExercises, before + max(1, done + resting))
    }

    /// How far through each part the athlete is (0...1), for a segmented progress bar.
    var partProgress: [Double] {
        workout.parts.indices.map { index in
            if index < partIndex { return 1 }
            if index > partIndex { return 0 }
            switch phase {
            case .partComplete, .finished: return 1
            case .ready, .countdown: return 0
            default: return progress
            }
        }
    }

    var isCoolDown: Bool { RoutineStage(rawValue: part.title) == .coolDown }

    var upcoming: [Step] {
        guard !steps.isEmpty else { return [] }
        var result: [Step] = []
        var index = stepIndex + 1
        while result.count < 3 && result.count < steps.count {
            if index >= steps.count {
                guard part.format.isAMRAP else { break }
                index = 0
            }
            result.append(steps[index])
            index += 1
        }
        return result
    }

    var canAdvanceManually: Bool {
        guard phase == .running, currentStep != nil else { return false }
        return !part.format.isEMOM
    }

    var advanceTitle: String {
        guard let step = currentStep else { return "Done" }
        if step.kind == .rest { return "Skip rest" }
        return step.duration == nil ? "Done" : "Skip"
    }

    var roundLabel: String {
        switch part.format {
        case .amrap: return "Round \(amrapRounds + 1)"
        default: return currentStep?.caption ?? ""
        }
    }

    var result: WorkoutResult {
        WorkoutResult(workout: workout, parts: results, startedAt: startedAt, bodyMassKg: bodyMassKg)
    }

    var usesDefaultBodyMass: Bool { bodyMassKg == nil }

    private var partMetMinutes: Double {
        guard let step = currentStep else { return completedStepMetMinutes }
        return completedStepMetMinutes + CalorieEstimator.activeMetMinutes(for: step, elapsed: stepElapsed, format: part.format)
    }

    var estimatedActiveKcal: Double {
        let inProgress = phase == .running || phase == .paused ? partMetMinutes : 0
        return CalorieEstimator.kilocalories(metMinutes: result.metMinutes + inProgress, bodyMassKg: bodyMassKg)
    }

    func setBodyMassKg(_ value: Double?) {
        guard phase == .ready, partIndex == 0 else { return }
        bodyMassKg = value.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
    }

    // MARK: - Controls

    func begin() {
        guard phase == .ready else { return }
        let lead: TimeInterval = partIndex == 0 ? 10 : 5
        countdownEnd = Date().addingTimeInterval(lead)
        countdownValue = Int(lead)
        phase = .countdown
        if countdownValue == 5 {
            cues.countDown(countdownValue)
        } else {
            var intro = "\(part.title). \(part.format.shortName)."
            if let first = currentStep?.item { intro += " First up, \(first.exercise.name)." }
            cues.say(intro)
        }
        startTicker()
    }

    func pause() {
        switch phase {
        case .countdown:
            stopTicker()
            cues.stopVoice()
            phase = .ready
        case .running:
            updateElapsed()
            guard phase == .running else { return }
            accumulated = partElapsed
            runStart = nil
            stopTicker()
            phase = .paused
        default:
            break
        }
    }

    func resume() {
        guard phase == .paused else { return }
        runStart = Date()
        phase = .running
        startTicker()
    }

    /// The athlete finished the current movement (or skips a timed step).
    func completeStep() {
        guard canAdvanceManually else { return }
        let requestedStep = currentStep?.id
        let requestedRound = amrapRounds
        updateElapsed()
        guard canAdvanceManually, requestedStep == currentStep?.id, requestedRound == amrapRounds else { return }
        cues.tap()
        advance(at: partElapsed)
    }

    func startNextPart() {
        guard phase == .partComplete, partIndex + 1 < workout.parts.count else { return }
        partIndex += 1
        preparePart()
        phase = .ready
        begin()
    }

    /// Ends the current part early and moves on.
    func skipPart() {
        guard phase == .running || phase == .paused else { return }
        updateElapsed()
        guard phase == .running || phase == .paused else { return }
        finishPart(completed: false)
    }

    /// Ends the whole workout, keeping results for any work done.
    func endWorkout() {
        skipPart()
        stopTicker()
        phase = .finished
    }

    func stop() {
        stopTicker()
        cues.deactivate()
    }

    // MARK: - Timing

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    private func stopTicker() {
        ticker?.cancel()
        ticker = nil
    }

    private func updateElapsed() {
        if let runStart {
            partElapsed = max(partElapsed, accumulated + Date().timeIntervalSince(runStart))
            processTime()
        }
    }

    func tick() {
        switch phase {
        case .countdown:
            guard let end = countdownEnd else { return }
            let remaining = Int(ceil(end.timeIntervalSinceNow))
            if remaining != countdownValue {
                countdownValue = remaining
                cues.countDown(remaining)
                if remaining >= 1 && remaining <= 3 { cues.tick() }
            }
            if remaining <= 0 { beginRunning() }
        case .running:
            updateElapsed()
        default:
            break
        }
    }

    private func beginRunning() {
        runStart = Date()
        accumulated = 0
        partElapsed = 0
        stepStart = 0
        lastBeep = -1
        phase = .running
        cues.go()
        cues.stopVoice()
        let instruction = currentStep.map(spoken) ?? ""
        cues.say(instruction.isEmpty ? "Go!" : "Go! \(instruction)")
    }

    private func processTime() {
        if let limit = part.format.timeLimit { partElapsed = min(partElapsed, limit) }
        while phase == .running, let duration = currentStep?.duration, duration > 0 {
            let end = stepStart + duration
            guard end <= partElapsed else { break }
            advance(at: end)
        }
        if phase == .running, let limit = part.format.timeLimit, partElapsed >= limit {
            finishPart(completed: part.format.isAMRAP)
            return
        }

        guard phase == .running, let remaining = stepRemaining ?? partRemaining else { return }
        let second = Int(ceil(remaining))
        if second >= 1 && second <= 3 && second != lastBeep {
            lastBeep = second
            cues.tick()
        }
    }

    private func advance(at time: TimeInterval) {
        guard let step = currentStep else { return }
        completedStepMetMinutes += CalorieEstimator.activeMetMinutes(for: step, elapsed: time - stepStart, format: part.format)
        stepStart = time
        if step.kind == .work { record(step) }
        lastBeep = -1

        if stepIndex + 1 >= steps.count {
            if part.format.isAMRAP {
                amrapRounds += 1
                roundPartialReps = 0
                stepIndex = 0
                cues.say("Round \(amrapRounds + 1).")
            } else {
                partElapsed = time
                finishPart(completed: true)
                return
            }
        } else {
            stepIndex += 1
        }
        announce(currentStep)
    }

    private func record(_ step: Step) {
        partReps += step.reps
        roundPartialReps += step.reps
        partVolume += step.volumeKg
    }

    private func announce(_ step: Step?) {
        guard let step else { return }
        switch step.kind {
        case .rest:
            cues.rest()
            let next = steps.indices.contains(stepIndex + 1) ? steps[stepIndex + 1] : nil
            if step.isSideSwitch, let side = next?.side {
                cues.say("Switch sides. \(side.spoken.capitalized).")
            } else if let next, let item = next.item {
                let side = next.side.map { ", \($0.spoken)" } ?? ""
                cues.say("Rest. Next up, \(item.exercise.name)\(side).")
            } else {
                cues.say("Rest.")
            }
        case .work:
            guard step.item != nil else { return }
            if step.duration != nil { cues.go() }
            cues.say(spoken(step))
        }
    }

    private func spoken(_ step: Step) -> String {
        guard let item = step.item else { return "" }
        let name = item.exercise.name
        let side = step.side.map { ", \($0.spoken)" } ?? ""
        if part.format.isIntervals { return name + side }
        switch item.target {
        case .reps(let n): return "\(n) \(name)\(side)"
        case .seconds(let s): return "\(name), \(s) seconds\(side)"
        case .meters(let m): return "\(name), \(m) meters"
        }
    }

    // MARK: - Parts

    private func preparePart() {
        completedStepMetMinutes = 0
        steps = Self.buildSteps(for: part)
        stepIndex = 0
        partElapsed = 0
        stepStart = 0
        accumulated = 0
        amrapRounds = 0
        partReps = 0
        partVolume = 0
        roundPartialReps = 0
        lastBeep = -1
        runStart = nil
    }

    private func finishPart(completed: Bool) {
        stopTicker()
        runStart = nil
        var duration = partElapsed
        if let limit = part.format.timeLimit { duration = min(duration, limit) }
        results.append(makeResult(duration: duration, completed: completed))

        if partIndex + 1 < workout.parts.count {
            phase = .partComplete
            cues.rest()
            cues.say("\(part.title) complete.")
        } else {
            phase = .finished
            cues.finish()
            cues.say("Workout complete. Great work!")
        }
    }

    private func makeResult(duration: TimeInterval, completed: Bool) -> PartResult {
        var text: String
        var value: Double?
        var isTime = false

        switch part.format {
        case .amrap:
            text = "\(amrapRounds) round\(amrapRounds == 1 ? "" : "s") + \(roundPartialReps) reps"
            value = Double(amrapRounds * 1000 + roundPartialReps)
        case .forTime:
            isTime = true
            if completed {
                text = Fmt.clock(duration)
                value = duration
            } else {
                let remainingReps = steps[min(stepIndex, steps.count)...]
                    .reduce(0) { $0 + $1.reps }
                text = "Capped · \(remainingReps) reps left"
                value = (part.format.timeLimit ?? duration) + Double(remainingReps)
            }
        default:
            text = completed ? "Completed in \(Fmt.clock(duration))" : "Stopped at \(Fmt.clock(duration))"
            value = nil
        }

        return PartResult(
            title: part.title,
            formatName: part.format.shortName,
            scoreText: text,
            scoreValue: value,
            scoreIsTime: isTime,
            duration: duration,
            reps: partReps,
            volumeKg: partVolume,
            scored: part.scored,
            completed: completed,
            metMinutes: partMetMinutes
        )
    }

    static func buildSteps(for part: ResolvedPart) -> [Step] {
        let items = part.items
        guard !items.isEmpty else { return [] }
        var steps: [Step] = []

        /// One-sided exercises are done as a left step followed by a right step.
        func sides(_ item: ResolvedItem) -> [Side?] {
            item.exercise.perSide ? [.left, .right] : [nil]
        }

        /// Timed targets are per side, so each side step gets the full time.
        func timed(_ item: ResolvedItem) -> TimeInterval? {
            if case .seconds(let s) = item.target { return TimeInterval(s) }
            return nil
        }

        /// Adds the work steps for one pass through an item (both sides when unilateral).
        func addWork(_ item: ResolvedItem, caption: String) {
            for side in sides(item) {
                steps.append(Step(kind: .work, item: item, duration: timed(item), caption: caption, side: side))
            }
        }

        switch part.format {
        case .amrap:
            for item in items { addWork(item, caption: "") }
        case .forTime(let rounds, _):
            let total = max(1, rounds)
            for round in 1...total {
                for item in items {
                    addWork(item, caption: total > 1 ? "Round \(round) of \(total)" : "Chipper")
                }
            }
        case .emom(let minutes, let every):
            // Each interval is time-boxed, so a one-sided move does both sides inside it.
            let interval = max(10, every)
            let count = max(1, minutes * 60 / interval)
            for i in 0..<count {
                let item = items[i % items.count]
                steps.append(Step(kind: .work, item: item, duration: TimeInterval(interval),
                                  caption: "Interval \(i + 1) of \(count)",
                                  side: item.exercise.perSide ? .both : nil))
            }
        case .intervals(let work, let rest, let rounds):
            // Every side of a one-sided exercise gets its own full work interval.
            let holds = items.flatMap { item in sides(item).map { (item, $0) } }
            let total = max(1, rounds) * holds.count
            var n = 0
            for _ in 1...max(1, rounds) {
                for (index, hold) in holds.enumerated() {
                    n += 1
                    steps.append(Step(kind: .work, item: hold.0, duration: TimeInterval(work),
                                      caption: "Interval \(n) of \(total)", side: hold.1))
                    if n < total && rest > 0 {
                        let switching = hold.1 == .left && holds.indices.contains(index + 1)
                        steps.append(Step(kind: .rest, item: nil, duration: TimeInterval(rest),
                                          caption: switching ? "Switch sides" : "Rest", isSideSwitch: switching))
                    }
                }
            }
        case .sets(let sets, let rest):
            let total = max(1, sets)
            for set in 1...total {
                for item in items { addWork(item, caption: "Set \(set) of \(total)") }
                if set < total && rest > 0 {
                    steps.append(Step(kind: .rest, item: nil, duration: TimeInterval(rest), caption: "Rest"))
                }
            }
        }
        return steps
    }
}
