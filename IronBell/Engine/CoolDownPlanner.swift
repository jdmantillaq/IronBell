import Foundation

/// Builds a 5-minute stretching cool-down tailored to the muscles a workout just trained.
enum CoolDownPlanner {
    static let title = "Cool-down"
    /// Target length of the cool-down in seconds.
    static let targetSeconds = 300
    /// Seconds to change position (or switch sides) between holds.
    static let transition = 5
    /// One-sided stretches need two holds (left and right). Aim for about 9 holds in total.
    static let holdBudget = 9

    /// Returns a cool-down part for the given workout parts, or nil if there's nothing to base it on.
    static func coolDown(for workoutID: String, after parts: [ResolvedPart]) -> ResolvedPart? {
        let worked = parts.filter { $0.title != "Warm-up" }.flatMap(\.items)
        guard !worked.isEmpty else { return nil }

        // How much each muscle was used. Earlier muscles in an exercise's list are its prime movers.
        var load: [Muscle: Double] = [:]
        for item in worked {
            for (index, muscle) in item.exercise.muscles.enumerated() where muscle != .heart {
                load[muscle, default: 0] += max(0.4, 1.0 - Double(index) * 0.2)
            }
        }

        // Greedily pick the stretch that relieves the most remaining load; once a muscle is
        // covered its weight drops so the routine spreads across the body.
        var remaining = load
        var pool = ExerciseLibrary.stretches
        var picked: [Exercise] = []
        var holds = 0
        while holds < holdBudget, !pool.isEmpty {
            let scores = pool.map { stretch in
                stretch.muscles.reduce(0) { $0 + (remaining[$1] ?? 0) } / Double(stretch.muscles.count).squareRoot()
            }
            guard let best = scores.indices.max(by: { scores[$0] < scores[$1] }) else { break }
            let stretch = pool.remove(at: best)
            picked.append(stretch)
            holds += stretch.perSide ? 2 : 1
            for muscle in stretch.muscles { remaining[muscle] = (remaining[muscle] ?? 0) * 0.35 }
        }

        // Perform them in library order: standing → kneeling → floor, so the athlete only goes down once.
        let order = Dictionary(uniqueKeysWithValues: ExerciseLibrary.stretches.enumerated().map { ($1.id, $0) })
        picked.sort { (order[$0.id] ?? 0) < (order[$1.id] ?? 0) }

        // Size each hold so all holds (each side counted) plus transitions fill about 5 minutes,
        // e.g. 9 holds × (30 s + 5 s) − 5 s = 5 min 10 s.
        let perHold = Double(targetSeconds + transition) / Double(max(holds, 1)) - Double(transition)
        let work = min(45, max(25, Int((perHold / 5).rounded()) * 5))
        let format = WorkoutFormat.intervals(work: work, rest: transition, rounds: 1)

        let items = picked.map { stretch in
            ResolvedItem(id: stableUUID("\(workoutID)-cooldown-\(stretch.id)"), exercise: stretch,
                         target: .seconds(work), weightKg: nil, original: nil)
        }
        return ResolvedPart(id: stableUUID("\(workoutID)-cooldown"), title: title, format: format,
                            items: items, scored: false)
    }

    /// Deterministic UUID so the cool-down keeps the same identity each time a workout is resolved.
    private static func stableUUID(_ key: String) -> UUID {
        var hash1: UInt64 = 0xcbf29ce484222325
        var hash2: UInt64 = 0x84222325cbf29ce4
        for byte in key.utf8 {
            hash1 = (hash1 ^ UInt64(byte)) &* 0x100000001b3
            hash2 = (hash2 &* 0x100000001b3) ^ UInt64(byte)
        }
        var bytes = [UInt8](repeating: 0, count: 16)
        for i in 0..<8 {
            bytes[i] = UInt8(truncatingIfNeeded: hash1 >> (i * 8))
            bytes[i + 8] = UInt8(truncatingIfNeeded: hash2 >> (i * 8))
        }
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
