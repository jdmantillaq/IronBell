import Foundation

/// What the athlete aims for in one item of a workout.
enum RepTarget: Hashable, Codable {
    case reps(Int)
    case seconds(Int)
    case meters(Int)

    func label(perSide: Bool) -> String {
        let side = perSide ? " / side" : ""
        switch self {
        case .reps(let n): return "\(n) rep\(n == 1 ? "" : "s")\(side)"
        case .seconds(let s): return s >= 60 && s % 60 == 0 ? "\(s / 60) min\(side)" : "\(s) s\(side)"
        case .meters(let m): return "\(m) m"
        }
    }

    /// Scales volume while keeping numbers tidy. Very low rep counts (e.g. get-ups) stay put.
    func scaled(by factor: Double) -> RepTarget {
        switch self {
        case .reps(let n):
            if n <= 3 { return self }
            return .reps(max(1, Int((Double(n) * factor).rounded())))
        case .seconds(let s):
            let scaled = (Double(s) * factor / 5).rounded() * 5
            return .seconds(max(10, Int(scaled)))
        case .meters(let m):
            let scaled = (Double(m) * factor / 10).rounded() * 10
            return .meters(max(50, Int(scaled)))
        }
    }

    /// A rough estimate in seconds, used for planning durations.
    func estimatedSeconds(perSide: Bool, secondsPerRep: Double = 2.8) -> Double {
        let sides = perSide ? 2.0 : 1.0
        switch self {
        case .reps(let n): return Double(n) * secondsPerRep * sides
        case .seconds(let s): return Double(s) * sides
        case .meters(let m): return Double(m) / 3.5
        }
    }
}

enum FormatKind: String, CaseIterable, Identifiable {
    case amrap = "AMRAP"
    case emom = "EMOM"
    case forTime = "For Time"
    case intervals = "Intervals"
    case strength = "Strength"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .amrap: return "arrow.triangle.2.circlepath"
        case .emom: return "clock.arrow.circlepath"
        case .forTime: return "stopwatch.fill"
        case .intervals: return "waveform.path.ecg"
        case .strength: return "scalemass.fill"
        }
    }
}

enum WorkoutFormat: Hashable, Codable {
    /// As many rounds as possible in the time.
    case amrap(minutes: Int)
    /// Every `every` seconds on the clock, perform the next item. Rest the remainder.
    case emom(minutes: Int, every: Int)
    /// Complete all rounds as fast as possible, within a time cap.
    case forTime(rounds: Int, capMinutes: Int)
    /// Each item for `work` seconds, then `rest`. The list repeats `rounds` times. 20/10 is a Tabata.
    case intervals(work: Int, rest: Int, rounds: Int)
    /// Strength sets: perform the item list, rest, repeat.
    case sets(sets: Int, rest: Int)

    var kind: FormatKind {
        switch self {
        case .amrap: return .amrap
        case .emom: return .emom
        case .forTime: return .forTime
        case .intervals: return .intervals
        case .sets: return .strength
        }
    }

    var isAMRAP: Bool {
        if case .amrap = self { return true }
        return false
    }

    var isEMOM: Bool {
        if case .emom = self { return true }
        return false
    }

    var isIntervals: Bool {
        if case .intervals = self { return true }
        return false
    }

    var shortName: String {
        switch self {
        case .amrap(let m): return "AMRAP \(m)"
        case .emom(let m, let every):
            if every == 60 { return "EMOM \(m)" }
            if every % 60 == 0 { return "E\(every / 60)MOM \(m)" }
            return "Every \(every)s · \(m) min"
        case .forTime(let rounds, _): return rounds > 1 ? "\(rounds) Rounds For Time" : "For Time"
        case .intervals(let work, let rest, _):
            return work == 20 && rest == 10 ? "Tabata" : "\(work)s on / \(rest)s off"
        case .sets(let sets, _): return "\(sets) Sets"
        }
    }

    var explanation: String {
        switch self {
        case .amrap(let m):
            return "As many rounds as possible in \(m) minutes. Tap Done after each movement. Your score is rounds + reps."
        case .emom(let m, let every):
            return "Every \(every == 60 ? "minute" : "\(every) seconds") for \(m) minutes, do the movement, then rest until the next interval starts."
        case .forTime(let rounds, let cap):
            return "Finish \(rounds > 1 ? "\(rounds) rounds" : "the work") as fast as you can. Time cap: \(cap) min. Your score is your time."
        case .intervals(let work, let rest, let rounds):
            return "Work \(work)s, rest \(rest)s, moving through each exercise. \(rounds) round\(rounds == 1 ? "" : "s"). Keep a steady, strong pace."
        case .sets(let sets, let rest):
            return "\(sets) sets with \(rest)s rest. Quality reps with a challenging bell. Tap Done after each set."
        }
    }

    /// Hard time limit for the part, if any.
    var timeLimit: TimeInterval? {
        switch self {
        case .amrap(let m): return TimeInterval(m * 60)
        case .forTime(_, let cap): return TimeInterval(cap * 60)
        default: return nil
        }
    }
}

struct WorkoutItem: Identifiable, Hashable {
    let id = UUID()
    var exerciseID: String
    var target: RepTarget
    /// nil means use the exercise's default load.
    var load: Load?

    static func reps(_ id: String, _ n: Int, _ load: Load? = nil) -> WorkoutItem {
        WorkoutItem(exerciseID: id, target: .reps(n), load: load)
    }

    static func secs(_ id: String, _ s: Int, _ load: Load? = nil) -> WorkoutItem {
        WorkoutItem(exerciseID: id, target: .seconds(s), load: load)
    }

    static func meters(_ id: String, _ m: Int) -> WorkoutItem {
        WorkoutItem(exerciseID: id, target: .meters(m), load: nil)
    }
}

struct WorkoutPart: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var format: WorkoutFormat
    var items: [WorkoutItem]
    /// Whether this part produces the workout's headline score.
    var scored: Bool = true
}

enum TrainingFocus: String, CaseIterable, Codable {
    case lower
    case upper
    case fullBody
    case engine
    case core
    case mobility

    var title: String {
        switch self {
        case .lower: return "Lower Body"
        case .upper: return "Upper Body"
        case .fullBody: return "Full Body"
        case .engine: return "Engine"
        case .core: return "Core"
        case .mobility: return "Mobility"
        }
    }

    var icon: String {
        switch self {
        case .lower: return "figure.strengthtraining.functional"
        case .upper: return "figure.strengthtraining.traditional"
        case .fullBody: return "figure.cross.training"
        case .engine: return "heart.circle.fill"
        case .core: return "figure.core.training"
        case .mobility: return "figure.flexibility"
        }
    }
}

struct Workout: Identifiable, Hashable {
    let id: String
    var name: String
    var tagline: String
    var details: String
    var focus: TrainingFocus
    /// 1 (easy) to 3 (hard)
    var difficulty: Int
    var parts: [WorkoutPart]
    var isCoachSession = false

    /// The part whose format best describes the workout.
    var primaryPart: WorkoutPart? {
        parts.first(where: { $0.scored && $0.format.kind != .strength }) ?? parts.first(where: { $0.scored }) ?? parts.first
    }

    var primaryKind: FormatKind { primaryPart?.format.kind ?? .amrap }

    static func == (lhs: Workout, rhs: Workout) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
