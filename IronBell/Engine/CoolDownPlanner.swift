import Foundation

enum RoutineStage: String {
    case warmUp = "Warm-up"
    /// Single-leg control work for the knees and ankles, done while the athlete is still fresh.
    case balance = "Balance"
    case coolDown = "Cool-down"
}

struct RoutinePlanner {
    let workout: Workout
    let parts: [ResolvedPart]
    let profile: Profile

    static func minutesPerEnd(sessionMinutes: Int) -> Int {
        min(5, max(2, sessionMinutes / 6))
    }

    private var minutes: Int {
        if workout.isCoachSession { return Self.minutesPerEnd(sessionMinutes: profile.sessionMinutes) }
        let seconds = parts.reduce(0) { $0 + $1.estimatedSeconds }
        return seconds < 360 ? 2 : seconds < 720 ? 3 : seconds < 900 ? 4 : 5
    }

    private var exercises: [Exercise] { parts.flatMap { $0.items.map(\.exercise) } }

    func warmUp() -> ResolvedPart {
        let main = exercises
        let categories = Set(main.map(\.category))
        let hinge = !categories.isDisjoint(with: [.ballistic, .hinge])
        let squat = categories.contains(.squat)
        let shoulder = !categories.isDisjoint(with: [.press, .pull, .carry]) || main.contains { $0.muscles.contains(.shoulders) }
        let hasBell = main.contains(where: \.usesKettlebell) && !profile.kettlebells.isEmpty
        var used = Set(main.map(\.id))
        var moves: [Exercise] = []
        func add(_ options: [String]) {
            for id in options where !used.contains(id) {
                // Bell moves only when the athlete owns a bell light enough for a warm-up at their level.
                guard let move = ExerciseLibrary.exercise(id), profile.canDo(move),
                      !move.usesKettlebell || (hasBell && profile.safeWeight(for: move, load: .light) != nil)
                else { continue }
                used.insert(id)
                moves.append(move)
                return
            }
        }

        add(["easy_march"])
        if minutes >= 4 { add(["jumping_jack", "high_knees"]) }
        if minutes >= 3 && (hinge || squat) { add(["worlds_greatest_stretch"]) }
        if minutes >= 4 || moves.count == 1 { add(["inchworm"]) }
        if minutes == 5 && !hinge && !squat { add(["glute_bridge", "superman"]) }
        if shoulder || (!hinge && !squat) { add(["reverse_snow_angel", "superman", "plank"]) }
        if hinge || squat { add(["glute_bridge", "plank", "superman"]) }
        if squat { add(["air_squat", "lunge", "goblet_hold"]) }
        if shoulder { add(["halo", "band_pull_apart", "inchworm", "plank", "superman"]) }
        if hinge { add(["kb_deadlift", "glute_bridge", "air_squat", "lunge"]) }
        if !hinge && !squat && !shoulder { add(["plank", "lunge", "air_squat"]) }
        return routine(.warmUp, moves: moves)
    }

    /// Seconds per side for each balance move, and the switch time between holds.
    static let balanceWork = 30
    static let balanceSwitch = 10

    /// Number of balance moves for a session: 2 for short sessions, up to 4 for long ones.
    /// Scales with the warm-up length (`minutesPerEnd`), which follows the session length.
    private static func balanceMoves(warmUpMinutes: Int) -> Int {
        warmUpMinutes <= 2 ? 2 : warmUpMinutes <= 4 ? 3 : 4
    }

    /// Whole minutes the balance block takes in a coach session (every move is done on both legs).
    static func balanceMinutes(sessionMinutes: Int) -> Int {
        let holds = balanceMoves(warmUpMinutes: minutesPerEnd(sessionMinutes: sessionMinutes)) * 2
        return Int((Double(holds * (balanceWork + balanceSwitch)) / 60).rounded(.up))
    }

    /// Single-leg holds, calf raises and landings that build stable knees and ankles.
    ///
    /// Bodyweight by default. Intermediate and advanced athletes hold a light bell for the
    /// static balance when they own one that `LoadSafety` allows; only they get the hop-and-stick.
    func balance() -> ResolvedPart {
        let count = Self.balanceMoves(warmUpMinutes: minutes)
        let beginner = profile.level == .beginner
        let main = Set(exercises.map(\.id))
        var moves: [Exercise] = []
        func add(_ options: [String]) {
            for id in options where !main.contains(id) && !moves.contains(where: { $0.id == id }) {
                guard let move = ExerciseLibrary.exercise(id), profile.canDo(move),
                      !move.usesKettlebell || profile.safeWeight(for: move, load: .light) != nil
                else { continue }
                moves.append(move)
                return
            }
        }

        add(beginner ? ["single_leg_stand"] : ["suitcase_balance", "single_leg_stand"])
        add(["sl_calf_raise"])
        if count >= 3 { add(["sl_reach", "single_leg_stand"]) }
        if count >= 4 { add(beginner ? ["single_leg_stand"] : ["skater_stick", "single_leg_stand"]) }

        let key = workout.id + "-balance"
        let items = moves.map { move in
            ResolvedItem(id: Self.stableUUID("\(key)-\(move.id)"), exercise: move, target: .seconds(Self.balanceWork),
                         weightKg: move.usesKettlebell ? profile.safeWeight(for: move, load: .light) : nil,
                         original: nil)
        }
        return ResolvedPart(id: Self.stableUUID(key), title: RoutineStage.balance.rawValue,
                            format: .intervals(work: Self.balanceWork, rest: Self.balanceSwitch, rounds: 1),
                            items: items, scored: false)
    }

    func coolDown() -> ResolvedPart {
        let main = exercises
        var load: [Muscle: Double] = [:]
        for exercise in main {
            for (index, muscle) in exercise.muscles.enumerated() where muscle != .heart {
                load[muscle, default: 0] += max(0.4, 1.0 - Double(index) * 0.2)
            }
        }

        var remaining = minutes * 2 - 1
        var selected = Set<String>()
        let stretches = ExerciseLibrary.stretches.filter { $0.isBodyweight && !main.contains($0) }
        func score(_ stretch: Exercise) -> Double {
            let coverage = stretch.muscles.reduce(0) { $0 + load[$1, default: 0] }
            let primary = stretch.muscles.first.map { load[$0, default: 0] } ?? 0
            return coverage / Double(stretch.muscles.count).squareRoot() + primary * 0.5
        }
        while remaining > 0 {
            let candidates = stretches.filter { !selected.contains($0.id) && (!$0.perSide || remaining >= 2) }
            guard let best = candidates.max(by: { score($0) < score($1) }), score(best) > 0 else { break }
            selected.insert(best.id)
            remaining -= best.perSide ? 2 : 1
            for muscle in best.muscles { load[muscle, default: 0] *= 0.2 }
        }
        let recovery = ["recovery_walk", "relaxed_breathing"].compactMap(ExerciseLibrary.exercise)
        return routine(.coolDown, moves: recovery + stretches.filter { selected.contains($0.id) })
    }

    private func routine(_ stage: RoutineStage, moves: [Exercise]) -> ResolvedPart {
        let transition = stage == .warmUp ? 8 : 5
        let holds = moves.reduce(0) { $0 + ($1.perSide ? 2 : 1) }
        let work = min(45, (minutes * 60 + transition + holds / 2) / max(1, holds) - transition)
        let key = workout.id + (stage == .warmUp ? "-warmup" : "-cooldown")
        let items = moves.map { move in
            ResolvedItem(id: Self.stableUUID("\(key)-\(move.id)"), exercise: move, target: .seconds(work),
                         weightKg: move.usesKettlebell ? profile.safeWeight(for: move, load: .light) : nil,
                         original: nil)
        }
        return ResolvedPart(id: Self.stableUUID(key), title: stage.rawValue,
                            format: .intervals(work: work, rest: transition, rounds: 1), items: items, scored: false)
    }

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
