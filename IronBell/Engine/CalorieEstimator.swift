import Foundation

/// Estimates energy burned using MET values (metabolic equivalents, roughly following the
/// Compendium of Physical Activities): kcal ≈ MET × body mass (kg) × hours.
///
/// The workout log stores weight-independent MET-minutes, so calories can be worked out later
/// with the athlete's body weight (read from Apple Health when the workout is saved there).
enum CalorieEstimator {
    /// Used when no body weight is available.
    static let defaultBodyMassKg = 75.0
    /// Light movement and elevated breathing during short rests between efforts.
    static let restMET = 2.5

    static func met(for exercise: Exercise) -> Double {
        switch exercise.id {
        case "double_under": return 12.3
        case "single_under": return 11.0
        case "run_200": return 9.8
        case "burpee", "mountain_climber", "jumping_jack", "high_knees": return 8.0
        case "snatch", "double_swing": return 10.0
        default: break
        }
        switch exercise.category {
        case .ballistic: return 9.0
        case .cardio: return 8.0
        case .squat, .hinge, .carry: return 6.0
        case .press, .pull: return 5.0
        case .core: return 3.8
        case .mobility: return 2.3
        }
    }

    /// Average MET for a part, blending working time with the rest built into its format.
    static func met(for part: ResolvedPart) -> Double {
        guard !part.items.isEmpty else { return restMET }
        let working = part.items.reduce(0) { $0 + met(for: $1.exercise) } / Double(part.items.count)
        let workFraction: Double
        switch part.format {
        case .intervals(let work, let rest, _):
            workFraction = Double(work) / Double(max(1, work + rest))
        case .sets(let sets, _):
            let total = part.estimatedSeconds
            let set = part.items.reduce(0) { $0 + $1.target.estimatedSeconds(perSide: $1.exercise.perSide) }
            workFraction = total > 0 ? min(1, Double(sets) * set / total) : 0.5
        case .emom:
            workFraction = 0.65
        case .amrap, .forTime:
            workFraction = 0.9
        }
        // Stretching is gentle all the way through, so its "rest" isn't any different.
        let rest = min(restMET, working)
        return workFraction * working + (1 - workFraction) * rest
    }

    static func kilocalories(metMinutes: Double, bodyMassKg: Double?) -> Double {
        metMinutes / 60 * (bodyMassKg ?? defaultBodyMassKg)
    }
}

extension WorkoutResult {
    /// MET × minutes across every part that was actually done.
    var metMinutes: Double {
        zip(workout.parts, parts).reduce(0) { total, pair in
            total + CalorieEstimator.met(for: pair.0) * pair.1.duration / 60
        }
    }
}
