import Foundation

/// Guard rails that keep prescriptions sensible for the athlete's level and equipment.
///
/// The coach picks weights from the bells the athlete owns. Without limits, someone who owns only
/// a heavy bell would be told to press, snatch or get up with it. These limits cap the weight per
/// movement type and level (based on common kettlebell coaching guidelines: beginners start around
/// 8–16 kg, and overhead and stability work uses lighter bells than swings, squats or deadlifts).
/// When no owned bell is light enough, the exercise is swapped for a bodyweight alternative.
enum LoadSafety {
    /// How demanding a movement is to load safely.
    enum Group {
        /// Slow, balance-dependent or around-the-head work: get-ups, windmills, renegade rows, halos.
        case stability
        /// Weight held or driven overhead: presses, snatches, thrusters.
        case overhead
        /// Swings, cleans, squats, lunges, rows and the floor press.
        case standard
        /// Low-skill heavy grinds: deadlifts and carries.
        case grind
    }

    static func group(for exercise: Exercise) -> Group {
        switch exercise.id {
        case "tgu", "windmill", "renegade_row", "halo", "around_world", "suitcase_balance": return .stability
        case "snatch", "thruster": return .overhead
        case "floor_press": return .standard
        default: break
        }
        switch exercise.category {
        case .press: return .overhead
        case .hinge where exercise.id == "kb_deadlift", .carry: return .grind
        default: return .standard
        }
    }

    /// Heaviest single bell (kg) to prescribe for this exercise at this level.
    /// For double-kettlebell work, this limit applies to each bell, reduced by a quarter.
    static func maxKg(for exercise: Exercise, level: FitnessLevel) -> Double {
        let limits: (beginner: Double, intermediate: Double, advanced: Double)
        switch group(for: exercise) {
        case .stability: limits = (8, 16, 24)
        case .overhead: limits = (12, 20, 28)
        case .standard: limits = (16, 24, 32)
        case .grind: limits = (24, 32, 48)
        }
        var limit: Double
        switch level {
        case .beginner: limit = limits.beginner
        case .intermediate: limit = limits.intermediate
        case .advanced: limit = limits.advanced
        }
        if exercise.usesPair { limit *= 0.75 }
        // Small tolerance so pound-sized bells (e.g. 35 lb ≈ 15.9 kg, 53 lb ≈ 24.04 kg) match their kg equivalents.
        return limit + 0.5
    }

    /// Hardest exercise difficulty (1–3) to program for a level. Workouts may stretch one step above the
    /// athlete's level, but never two: a beginner never gets snatches, windmills or double presses.
    static func maxDifficulty(for level: FitnessLevel) -> Int {
        switch level {
        case .beginner: return 2
        case .intermediate, .advanced: return 3
        }
    }

    /// Bounds on the combined level × feedback volume multiplier, so repeated "too easy" ratings
    /// can't keep inflating reps (e.g. 100 swings would otherwise grow to almost 190).
    static let intensityRange: ClosedRange<Double> = 0.5...1.5
}

extension Profile {
    /// A bell from the athlete's collection for this exercise, never heavier than `LoadSafety` allows.
    ///
    /// `load` picks within the bells that are safe: light → lightest, heavy → heaviest.
    /// Returns nil when the athlete owns no kettlebells, or none light enough for this movement.
    func safeWeight(for exercise: Exercise, load: Load) -> Double? {
        guard load != .none else { return nil }
        let limit = LoadSafety.maxKg(for: exercise, level: level)
        let pool = kettlebells
            .filter { exercise.usesPair ? $0.count >= 2 : $0.count >= 1 }
            .map(\.weightKg)
            .filter { $0 <= limit }
        let weights = Array(Set(pool)).sorted()
        guard !weights.isEmpty else { return nil }
        switch load {
        case .none: return nil
        case .light: return weights[0]
        case .medium: return weights[(weights.count - 1) / 2]
        case .heavy: return weights[weights.count - 1]
        }
    }

    /// True when the athlete owns bells for this exercise but every one is too heavy for it at their level.
    /// (Dumbbell users enter no weights, so they're never flagged.)
    func ownsOnlyTooHeavyBells(for exercise: Exercise) -> Bool {
        guard exercise.usesKettlebell, !gear.contains(.dumbbells) else { return false }
        let owned = kettlebells.filter { exercise.usesPair ? $0.count >= 2 : $0.count >= 1 }
        guard !owned.isEmpty else { return false }
        return safeWeight(for: exercise, load: .light) == nil
    }
}
