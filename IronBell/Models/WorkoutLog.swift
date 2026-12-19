import Foundation
import SwiftData

enum Feeling: Int, CaseIterable, Identifiable {
    case easy = 1
    case right = 2
    case hard = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .easy: return "Too easy"
        case .right: return "Just right"
        case .hard: return "Too hard"
        }
    }

    var icon: String {
        switch self {
        case .easy: return "tortoise.fill"
        case .right: return "hand.thumbsup.fill"
        case .hard: return "flame.fill"
        }
    }

    /// How the coach adjusts future volume.
    var intensityChange: Double {
        switch self {
        case .easy: return 0.05
        case .right: return 0.0
        case .hard: return -0.05
        }
    }
}

@Model
final class WorkoutLog {
    var id: UUID = UUID()
    var date: Date = Date()
    var workoutID: String = ""
    var workoutName: String = ""
    var focus: String = ""
    var isCoachSession: Bool = false
    var durationSeconds: Double = 0
    var scoreText: String = ""
    var scoreValue: Double?
    var scoreIsTime: Bool = false
    var totalReps: Int = 0
    var volumeKg: Double = 0
    var feelingRaw: Int = 2
    var exerciseIDs: [String] = []
    var partLines: [String] = []
    /// Weight-independent effort (MET × minutes), used to estimate calories burned.
    var metMinutes: Double = 0

    private(set) var estimatedActiveKcal: Double?

    func kilocalories(bodyMassKg: Double?) -> Double {
        estimatedActiveKcal ?? CalorieEstimator.kilocalories(metMinutes: metMinutes, bodyMassKg: bodyMassKg)
    }

    init(result: WorkoutResult, feeling: Feeling) {
        let main = result.mainPart
        id = UUID()
        date = result.startedAt
        workoutID = result.workout.id
        workoutName = result.workout.name
        focus = result.workout.workout.focus.rawValue
        isCoachSession = result.workout.workout.isCoachSession
        durationSeconds = result.duration
        scoreText = main?.scoreText ?? "Completed"
        scoreValue = main?.scoreValue
        scoreIsTime = main?.scoreIsTime ?? false
        totalReps = result.reps
        volumeKg = result.volumeKg
        feelingRaw = feeling.rawValue
        exerciseIDs = result.workout.exerciseIDs
        partLines = result.parts.map { "\($0.title) · \($0.formatName): \($0.scoreText)" }
        metMinutes = result.metMinutes
        estimatedActiveKcal = result.estimatedActiveKcal
    }

    var feeling: Feeling { Feeling(rawValue: feelingRaw) ?? .right }

    /// Rebuilds a log from a copy stored outside the app (Apple Health).
    init(snapshot s: WorkoutLogSnapshot) {
        id = s.id
        date = s.date
        workoutID = s.workoutID
        workoutName = s.workoutName
        focus = s.focus
        isCoachSession = s.isCoachSession
        durationSeconds = s.durationSeconds
        scoreText = s.scoreText
        scoreValue = s.scoreValue
        scoreIsTime = s.scoreIsTime
        totalReps = s.totalReps
        volumeKg = s.volumeKg
        feelingRaw = s.feelingRaw
        exerciseIDs = s.exerciseIDs
        partLines = s.partLines
        metMinutes = s.metMinutes ?? 0
        estimatedActiveKcal = s.estimatedActiveKcal
    }

    var snapshot: WorkoutLogSnapshot {
        WorkoutLogSnapshot(id: id, date: date, workoutID: workoutID, workoutName: workoutName, focus: focus,
                           isCoachSession: isCoachSession, durationSeconds: durationSeconds, scoreText: scoreText,
                           scoreValue: scoreValue, scoreIsTime: scoreIsTime, totalReps: totalReps, volumeKg: volumeKg,
                           feelingRaw: feelingRaw, exerciseIDs: exerciseIDs, partLines: partLines,
                           metMinutes: metMinutes, estimatedActiveKcal: estimatedActiveKcal)
    }
}

/// Plain, Codable copy of a `WorkoutLog`, stored as JSON in the workout's Apple Health metadata
/// so history can be restored after the app is deleted and reinstalled.
struct WorkoutLogSnapshot: Codable, Sendable {
    var id: UUID
    var date: Date
    var workoutID: String
    var workoutName: String
    var focus: String
    var isCoachSession: Bool
    var durationSeconds: Double
    var scoreText: String
    var scoreValue: Double?
    var scoreIsTime: Bool
    var totalReps: Int
    var volumeKg: Double
    var feelingRaw: Int
    var exerciseIDs: [String]
    var partLines: [String]
    /// Optional so workouts saved to Health before calorie tracking still decode.
    var metMinutes: Double?
    let estimatedActiveKcal: Double?
}

enum PersonalBest {
    /// Best log for a workout: lowest time for timed scores, highest otherwise.
    static func best(in logs: [WorkoutLog]) -> WorkoutLog? {
        let scored = logs.filter { $0.scoreValue != nil }
        guard let first = scored.first else { return nil }
        if first.scoreIsTime {
            return scored.min { ($0.scoreValue ?? .infinity) < ($1.scoreValue ?? .infinity) }
        }
        return scored.max { ($0.scoreValue ?? 0) < ($1.scoreValue ?? 0) }
    }

    static func isNewBest(_ value: Double?, isTime: Bool, previous: [WorkoutLog]) -> Bool {
        guard let value else { return false }
        guard let top = Self.best(in: previous), let bestValue = top.scoreValue else { return false }
        return isTime ? value < bestValue : value > bestValue
    }
}
