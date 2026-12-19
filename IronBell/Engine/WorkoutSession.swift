import Foundation

/// A workout in progress, saved so the athlete can pick up where they stopped if the app is closed.
///
/// The resolved workout is stored as-is (exercise IDs, targets and weights) rather than regenerated,
/// because coach sessions and equipment swaps can change between launches.
struct SessionSnapshot: Codable, Identifiable {
    let savedAt: Date
    let workout: WorkoutSnapshot
    let state: WorkoutEngine.State

    var id: String { "\(workout.id)-\(state.startedAt.timeIntervalSince1970)" }

    init(engine: WorkoutEngine) {
        savedAt = .now
        workout = WorkoutSnapshot(engine.workout)
        state = engine.state
    }

    /// Rebuilds a ready-to-show engine, or nil if the saved workout references exercises that no longer exist.
    func makeEngine() -> WorkoutEngine? {
        guard let resolved = workout.resolved() else { return nil }
        return WorkoutEngine(workout: resolved, restoring: state)
    }
}

struct WorkoutSnapshot: Codable {
    struct Item: Codable {
        let id: UUID
        let exerciseID: String
        let target: RepTarget
        let weightKg: Double?
        let originalID: String?
    }

    struct Part: Codable {
        let id: UUID
        let title: String
        let format: WorkoutFormat
        let scored: Bool
        let items: [Item]
    }

    let id: String
    let name: String
    let tagline: String
    let details: String
    let focus: TrainingFocus
    let difficulty: Int
    let isCoachSession: Bool
    let parts: [Part]

    init(_ resolved: ResolvedWorkout) {
        let w = resolved.workout
        id = w.id
        name = w.name
        tagline = w.tagline
        details = w.details
        focus = w.focus
        difficulty = w.difficulty
        isCoachSession = w.isCoachSession
        parts = resolved.parts.map { part in
            Part(id: part.id, title: part.title, format: part.format, scored: part.scored,
                 items: part.items.map {
                     Item(id: $0.id, exerciseID: $0.exercise.id, target: $0.target,
                          weightKg: $0.weightKg, originalID: $0.original?.id)
                 })
        }
    }

    func resolved() -> ResolvedWorkout? {
        var resolvedParts: [ResolvedPart] = []
        for part in parts {
            var items: [ResolvedItem] = []
            for item in part.items {
                guard let exercise = ExerciseLibrary.exercise(item.exerciseID) else { return nil }
                items.append(ResolvedItem(id: item.id, exercise: exercise, target: item.target, weightKg: item.weightKg,
                                          original: item.originalID.flatMap(ExerciseLibrary.exercise)))
            }
            resolvedParts.append(ResolvedPart(id: part.id, title: part.title, format: part.format,
                                              items: items, scored: part.scored))
        }
        guard !resolvedParts.isEmpty else { return nil }
        // The programmed parts aren't needed to play or log a workout, only the resolved ones.
        let workout = Workout(id: id, name: name, tagline: tagline, details: details, focus: focus,
                              difficulty: difficulty, parts: [], isCoachSession: isCoachSession)
        return ResolvedWorkout(workout: workout, parts: resolvedParts)
    }
}

/// Persists the single in-progress workout session.
enum SessionStore {
    private static let key = "ironbell.activeSession.v1"
    /// Sessions older than this are treated as abandoned.
    private static let maxAge: TimeInterval = 12 * 60 * 60

    static func save(_ engine: WorkoutEngine) {
        guard engine.hasStarted, let data = try? JSONEncoder().encode(SessionSnapshot(engine: engine)) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func load() -> SessionSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snapshot = try? JSONDecoder().decode(SessionSnapshot.self, from: data)
        else { return nil }
        guard Date.now.timeIntervalSince(snapshot.savedAt) < maxAge else {
            clear()
            return nil
        }
        return snapshot
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
