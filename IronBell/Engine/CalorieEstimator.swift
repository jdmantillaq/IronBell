import Foundation

enum CalorieEstimator {
    /// Used when no body weight is available.
    static let defaultBodyMassKg = 80.0
    /// Light movement and elevated breathing during short rests between efforts.
    static let restMET = 2.5

    static func met(for exercise: Exercise) -> Double {
        switch exercise.id {
        case "easy_march": return 3.0
        case "recovery_walk": return 2.0
        case "relaxed_breathing": return 1.3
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

    static func activeMetMinutes(for step: WorkoutEngine.Step, elapsed: TimeInterval, format: WorkoutFormat) -> Double {
        let seconds = max(0, min(elapsed, step.duration ?? elapsed))
        guard let item = step.item else { return (restMET - 1) * seconds / 60 }
        let effort = met(for: item.exercise)
        let work = format.isEMOM
            ? min(seconds, item.target.estimatedSeconds(perSide: item.exercise.perSide))
            : seconds
        let recovery = min(effort, restMET)
        return ((effort - 1) * work + (recovery - 1) * (seconds - work)) / 60
    }

    static func kilocalories(metMinutes: Double, bodyMassKg: Double?) -> Double {
        metMinutes / 60 * (bodyMassKg ?? defaultBodyMassKg)
    }
}
