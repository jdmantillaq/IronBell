import Foundation

struct ResolvedItem: Identifiable, Hashable {
    let id: UUID
    let exercise: Exercise
    let target: RepTarget
    let weightKg: Double?
    /// The originally programmed exercise, when it had to be swapped for the athlete's equipment.
    let original: Exercise?

    var repCount: Int {
        if case .reps(let n) = target { return n * (exercise.perSide ? 2 : 1) }
        return 0
    }

    var targetLabel: String { target.label(perSide: exercise.perSide) }

    /// Rough time to complete this item once (both sides for one-sided moves).
    var estimatedSeconds: Double {
        target.estimatedSeconds(perSide: exercise.perSide, secondsPerRep: exercise.secondsPerRep)
    }

    /// Kilograms moved by completing this item once.
    var volumeKg: Double {
        guard let w = weightKg else { return 0 }
        return Double(repCount) * w * (exercise.usesPair ? 2 : 1)
    }
}

struct ResolvedPart: Identifiable, Hashable {
    let id: UUID
    let title: String
    let format: WorkoutFormat
    let items: [ResolvedItem]
    let scored: Bool

    /// Interval formats are effort-based, so rep targets aren't shown.
    var showsTargets: Bool { !format.isIntervals }

    var estimatedSeconds: Double {
        switch format {
        case .amrap(let m), .emom(let m, _):
            return Double(m * 60)
        case .forTime(let rounds, let cap):
            let round = items.reduce(0) { $0 + $1.estimatedSeconds }
            return min(Double(cap * 60), round * Double(rounds))
        case .intervals(let work, let rest, let rounds):
            // One-sided exercises take one interval per side.
            let holds = items.reduce(0) { $0 + ($1.exercise.perSide ? 2 : 1) }
            return Double(rounds * holds * (work + rest) - rest)
        case .sets(let sets, let rest):
            let set = items.reduce(0) { $0 + $1.estimatedSeconds }
            return Double(sets) * set + Double(max(0, sets - 1) * rest)
        }
    }
}

struct ResolvedWorkout: Identifiable, Hashable {
    let workout: Workout
    let parts: [ResolvedPart]

    var id: String { workout.id }
    var name: String { workout.name }

    var allItems: [ResolvedItem] { parts.flatMap(\.items) }

    var substitutions: [ResolvedItem] { allItems.filter { $0.original != nil } }

    var isAdapted: Bool { !substitutions.isEmpty }

    var estimatedMinutes: Int {
        let seconds = parts.reduce(0) { $0 + $1.estimatedSeconds }
        return max(1, Int((seconds / 60).rounded()))
    }

    var exerciseIDs: [String] {
        var seen = Set<String>()
        return allItems.map(\.exercise.id).filter { seen.insert($0).inserted }
    }

    var requirements: Set<Requirement> {
        allItems.reduce(into: Set<Requirement>()) { $0.formUnion($1.exercise.requirements) }
    }

    static func == (lhs: ResolvedWorkout, rhs: ResolvedWorkout) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// Turns a programmed workout into one the athlete can do right now: swaps exercises for the
/// equipment they own, scales volume to their level and feedback, and suggests kettlebell weights.
enum WorkoutResolver {
    static func resolve(_ workout: Workout, profile: Profile) -> ResolvedWorkout {
        let training = workout.parts.filter { part in
            workout.focus == .mobility || (RoutineStage(rawValue: part.title) == nil)
        }
        var parts = training.map { resolve($0, focus: workout.focus, profile: profile) }
        if workout.focus != .mobility, !parts.isEmpty {
            let planner = RoutinePlanner(workout: workout, parts: parts, profile: profile)
            let balance = planner.balance()
            parts.insert(planner.warmUp(), at: 0)
            if !balance.items.isEmpty { parts.insert(balance, at: 1) }
            parts.append(planner.coolDown())
        }
        return ResolvedWorkout(workout: workout, parts: parts)
    }

    static func resolve(_ part: WorkoutPart, focus: TrainingFocus, profile: Profile) -> ResolvedPart {
        let available = profile.available
        let factor = profile.effectiveIntensity
        let items = part.items.map { resolve($0, available: available, factor: factor, profile: profile) }
        return adaptIntervals(ResolvedPart(id: part.id, title: part.title, format: part.format,
                                           items: items, scored: part.scored), focus: focus, factor: factor)
    }

    static func resolve(_ item: WorkoutItem, available: Set<Requirement>, factor: Double, profile: Profile) -> ResolvedItem {
        let programmed = ExerciseLibrary.exercise(item.exerciseID) ?? fallback
        let chosen = safeChoice(for: programmed, profile: profile, available: available)
        var target = item.target
        if chosen.id != programmed.id {
            target = convert(target, from: programmed, to: chosen)
        }
        target = target.scaled(by: factor)

        var weight: Double?
        if chosen.usesKettlebell {
            var load = item.load ?? chosen.defaultLoad
            if load == .none { load = .medium }
            // Never heavier than LoadSafety allows for this movement and level.
            weight = profile.safeWeight(for: chosen, load: load)
        }

        return ResolvedItem(
            id: item.id,
            exercise: chosen,
            target: target,
            weightKg: weight,
            original: chosen.id == programmed.id ? nil : programmed
        )
    }

    /// Scales high-intensity interval blocks (Tabata 20/10 and similar) to the athlete.
    ///
    /// `factor` is fitness level × the intensity learned from "too easy / too hard" feedback
    /// (beginner 0.75, intermediate 1.0, advanced 1.25, each nudged ±5% per session):
    /// - below 0.85: shorter work, double rest, fewer rounds (Tabata → 15s on / 20s off)
    /// - 0.85–0.95: same work, 50% more rest (Tabata → 20s on / 15s off)
    /// - 0.95–1.1: the protocol as written
    /// - 1.1–1.2: 25% more rounds
    /// - 1.2 and up: 5s more work and 25% more rounds (Tabata → 25s on / 10s off)
    ///
    /// Warm-ups and stretching blocks keep their timings, since they aren't about effort.
    static func adaptIntervals(_ part: ResolvedPart, focus: TrainingFocus, factor: Double) -> ResolvedPart {
        guard case .intervals(let work, let rest, let rounds) = part.format,
              focus != .mobility,
              RoutineStage(rawValue: part.title) == nil,
              rest > 0, work <= 45, rest <= 30,
              !part.items.allSatisfy({ $0.exercise.category == .mobility })
        else { return part }

        func snap(_ seconds: Double, min lower: Int) -> Int {
            max(lower, Int((seconds / 5).rounded()) * 5)
        }
        var newWork = work, newRest = rest, newRounds = rounds
        switch factor {
        case ..<0.85:
            newWork = snap(Double(work) * 0.75, min: 10)
            newRest = snap(Double(rest) * 2, min: 5)
            newRounds = max(2, Int((Double(rounds) * 0.75).rounded()))
        case ..<0.95:
            newRest = snap(Double(rest) * 1.5, min: 5)
        case ..<1.1:
            break
        case ..<1.2:
            newRounds = Int((Double(rounds) * 1.25).rounded())
        default:
            newWork = work + 5
            newRounds = Int((Double(rounds) * 1.25).rounded())
        }
        guard (newWork, newRest, newRounds) != (work, rest, rounds) else { return part }

        // Timed items follow the new work interval; rep targets are left as programmed.
        let items = part.items.map { item -> ResolvedItem in
            guard case .seconds = item.target else { return item }
            return ResolvedItem(id: item.id, exercise: item.exercise, target: .seconds(newWork),
                                weightKg: item.weightKg, original: item.original)
        }
        return ResolvedPart(id: part.id, title: part.title,
                            format: .intervals(work: newWork, rest: newRest, rounds: newRounds),
                            items: items, scored: part.scored)
    }

    private static var fallback: Exercise { ExerciseLibrary.exercise("burpee")! }

    /// The programmed exercise when it's safe for this athlete, otherwise the closest alternative that is:
    /// - the athlete has the equipment,
    /// - it's at most one step above their level (`LoadSafety.maxDifficulty`),
    /// - they own a bell light enough for it, if it needs one (`LoadSafety.maxKg`).
    static func safeChoice(for exercise: Exercise, profile: Profile, available: Set<Requirement>) -> Exercise {
        let maxDifficulty = LoadSafety.maxDifficulty(for: profile.level)
        return bestAvailable(for: exercise) { candidate in
            candidate.requirements.isSubset(of: available)
                && candidate.difficulty <= maxDifficulty
                && !profile.ownsOnlyTooHeavyBells(for: candidate)
        }
    }

    static func bestAvailable(for exercise: Exercise, available: Set<Requirement>) -> Exercise {
        bestAvailable(for: exercise) { $0.requirements.isSubset(of: available) }
    }

    /// Breadth-first search through the substitution graph for the first exercise that passes `isSuitable`.
    static func bestAvailable(for exercise: Exercise, where isSuitable: (Exercise) -> Bool) -> Exercise {
        if isSuitable(exercise) { return exercise }

        var visited: Set<String> = [exercise.id]
        var queue = ExerciseLibrary.substitutes[exercise.id] ?? []
        while !queue.isEmpty {
            let id = queue.removeFirst()
            guard !visited.contains(id), let candidate = ExerciseLibrary.exercise(id) else { continue }
            visited.insert(id)
            if isSuitable(candidate) { return candidate }
            queue.append(contentsOf: ExerciseLibrary.substitutes[id] ?? [])
        }

        if let sameCategory = ExerciseLibrary.all.first(where: { $0.category == exercise.category && isSuitable($0) }) {
            return sameCategory
        }
        return fallback
    }

    static func convert(_ target: RepTarget, from: Exercise, to: Exercise) -> RepTarget {
        switch (target, to.measure) {
        case (.reps(let n), .reps):
            if from.perSide && !to.perSide { return .reps(n * 2) }
            if !from.perSide && to.perSide { return .reps(max(1, n / 2)) }
            return target
        case (.seconds, .seconds), (.meters, .meters):
            return target
        case (.reps(let n), .seconds):
            return .seconds(max(15, min(60, n * 3)))
        case (.seconds(let s), .reps):
            return .reps(max(5, s / 3))
        case (.meters(let m), .reps):
            return .reps(max(10, m / 4))
        case (.meters(let m), .seconds):
            return .seconds(max(20, m / 4))
        case (.reps(let n), .meters):
            return .meters(n * 10)
        case (.seconds(let s), .meters):
            return .meters(s * 4)
        }
    }
}
