import Foundation

/// Deterministic RNG so the coach produces the same session all day (until shuffled).
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E37_79B9_7F4A_7C15
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// An adaptive daily coach. It builds a CrossFit-style session (warm-up → strength → WOD → finisher)
/// from the athlete's goal, level, equipment, session length and recent training focus.
enum CoachGenerator {
    // Movement pools by role.
    static let strengthLower = ["double_front_squat", "goblet_squat", "kb_deadlift", "front_rack_lunge", "sl_rdl",
                                "goblet_bss", "suitcase_bss", "double_bss", "bulgarian_split_squat"]
    static let strengthUpper = ["double_press", "strict_press", "push_press", "floor_press", "bent_row", "pull_up"]
    static let strengthFull = ["clean_press", "tgu", "thruster", "double_clean"]
    static let ballistic = ["two_hand_swing", "one_arm_swing", "alt_swing", "snatch", "kb_clean", "high_pull", "double_swing"]
    static let lowerMetcon = ["goblet_squat", "front_rack_lunge", "box_jump", "air_squat", "jump_squat", "step_up", "thruster", "lunge",
                              "bulgarian_split_squat", "goblet_bss"]
    static let upperMetcon = ["push_up", "push_press", "renegade_row", "pull_up", "toes_to_bar", "clean_press", "bench_dip"]
    static let cardio = ["burpee", "jumping_jack", "single_under", "double_under", "mountain_climber", "run_200"]
    static let core = ["hollow_hold", "russian_twist", "plank", "sit_up", "v_up", "around_world", "windmill", "side_plank", "superman"]

    static let baseReps: [String: Int] = [
        "two_hand_swing": 15, "one_arm_swing": 8, "alt_swing": 16, "snatch": 5, "kb_clean": 5, "high_pull": 12,
        "double_swing": 10, "goblet_squat": 10, "front_rack_lunge": 5, "box_jump": 8, "air_squat": 15,
        "jump_squat": 10, "step_up": 12, "thruster": 10, "lunge": 16, "push_up": 10, "push_press": 6,
        "renegade_row": 4, "pull_up": 5, "toes_to_bar": 6, "clean_press": 4, "bench_dip": 12, "burpee": 8,
        "jumping_jack": 30, "single_under": 60, "double_under": 25, "mountain_climber": 24, "sit_up": 15,
        "v_up": 10, "russian_twist": 20, "around_world": 10, "windmill": 3, "double_clean": 5,
        "double_front_squat": 6, "double_press": 5, "tgu": 1, "kb_deadlift": 10, "sl_rdl": 6,
        "strict_press": 5, "floor_press": 8, "bent_row": 8,
        "superman": 12, "reverse_snow_angel": 10,
        // Per-side counts: the engine runs the left leg, then the right.
        "bulgarian_split_squat": 8, "goblet_bss": 6, "suitcase_bss": 6, "double_bss": 5,
    ]

    static func session(for date: Date, profile: Profile, recentFocuses: [String], variation: Int) -> Workout {
        let calendar = Calendar.current
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        var rng = SeededGenerator(seed: UInt64(max(0, day)) &* 1_000_003 &+ UInt64(max(0, variation)) &* 7919)
        let available = profile.available

        func pick(_ pool: [String], _ count: Int, excluding: Set<String> = []) -> [String] {
            let candidates = pool.compactMap { id -> Exercise? in
                guard !excluding.contains(id), let ex = ExerciseLibrary.exercise(id) else { return nil }
                return ex
            }
            // Doable with the athlete's gear and bells (not only too-heavy ones).
            let equipped = candidates.filter {
                $0.requirements.isSubset(of: available) && !profile.ownsOnlyTooHeavyBells(for: $0)
            }
            let usable = equipped.filter { $0.difficulty <= maxDifficulty(profile.level) }
            if !usable.isEmpty {
                return Array(usable.map(\.id).shuffled(using: &rng).prefix(count))
            }
            // Nothing at their level: take the easiest equipped moves rather than random hard ones.
            // (The resolver still swaps anything unsafe for an alternative.)
            let easiest = (equipped.isEmpty ? candidates : equipped)
                .sorted { $0.difficulty < $1.difficulty }
            return Array(easiest.prefix(count).map(\.id))
        }

        // 1. Decide today's focus, avoiding repeats of recent sessions.
        let focus = chooseFocus(goal: profile.goal, recent: recentFocuses, rng: &rng)
        let minutes = profile.sessionMinutes
        var parts: [WorkoutPart] = []
        var used = Set<String>()

        // Warm-up, balance block and cool-down are added around the main work by the resolver.
        var remaining = minutes - 2 * RoutinePlanner.minutesPerEnd(sessionMinutes: minutes)
            - (focus == .mobility ? 0 : RoutinePlanner.balanceMinutes(sessionMinutes: minutes))

        // 2. Strength block.
        let wantsStrength = focus != .engine &&
            (profile.goal == .strength || profile.goal == .athletic || minutes >= 30)
        if wantsStrength && remaining >= 14 {
            let pool: [String]
            switch focus {
            case .lower: pool = strengthLower
            case .upper: pool = strengthUpper
            default: pool = strengthFull + [strengthLower[0], strengthUpper[0]]
            }
            let reps = profile.goal == .strength ? 5 : 8
            let sets = minutes <= 20 || profile.level == .beginner ? 3 : (profile.goal == .strength ? 5 : 4)
            var items: [WorkoutItem] = []
            for id in pick(pool, profile.level == .advanced || profile.goal == .strength ? 2 : 1) {
                used.insert(id)
                let n = id == "tgu" ? 1 : (id == "double_press" || id == "clean_press" ? max(3, reps - 2) : reps)
                items.append(.reps(id, n, .heavy))
            }
            let strength = WorkoutPart(
                title: "Strength",
                format: .sets(sets: sets, rest: profile.goal == .strength ? 120 : 90),
                items: items,
                scored: false
            )
            parts.append(strength)
            let resolved = WorkoutResolver.resolve(strength, focus: focus, profile: profile)
            remaining -= Int((resolved.estimatedSeconds / 60).rounded())
        }

        // 3. The WOD.
        let finisherMinutes = minutes >= 40 ? 5 : 0
        let wodMinutes = max(6, min(24, remaining - finisherMinutes))
        var wodIDs: [String] = []
        wodIDs += pick(ballistic, 1, excluding: used)
        switch focus {
        case .lower:
            wodIDs += pick(lowerMetcon, 2, excluding: used.union(wodIDs))
            wodIDs += pick(cardio, 1)
        case .upper:
            wodIDs += pick(upperMetcon, 2, excluding: used.union(wodIDs))
            wodIDs += pick(cardio, 1)
        case .engine:
            wodIDs += pick(cardio, 1)
            wodIDs += pick(lowerMetcon, 1, excluding: used.union(wodIDs))
            wodIDs += pick(upperMetcon, 1, excluding: used.union(wodIDs))
        default:
            wodIDs += pick(lowerMetcon, 1, excluding: used.union(wodIDs))
            wodIDs += pick(upperMetcon, 1, excluding: used.union(wodIDs))
            if wodMinutes >= 12 { wodIDs += pick(cardio, 1) }
        }
        let wod = makeWOD(ids: wodIDs, minutes: wodMinutes, goal: profile.goal, rng: &rng)
        parts.append(wod)

        // 4. Optional core finisher on longer sessions.
        if finisherMinutes > 0 {
            let coreMoves = pick(core, 2)
            parts.append(WorkoutPart(
                title: "Finisher",
                format: .intervals(work: 20, rest: 10, rounds: 4),
                items: coreMoves.map { .secs($0, 20) },
                scored: false
            ))
        }

        let weekday = date.formatted(.dateTime.weekday(.wide))
        let difficulty = profile.level == .beginner ? 1 : (profile.level == .intermediate ? 2 : 3)
        return Workout(
            id: "coach-\(day)-\(variation)",
            name: "\(focus.title) · \(wod.format.shortName)",
            tagline: "Your \(weekday) session, built for your goal and gear",
            details: "Generated by your coach from your goal (\(profile.goal.title.lowercased())), level, equipment and recent training. Give feedback when you finish and future sessions will adapt.",
            focus: focus,
            difficulty: difficulty,
            parts: parts,
            isCoachSession: true
        )
    }

    static func maxDifficulty(_ level: FitnessLevel) -> Int {
        switch level {
        case .beginner: return 1
        case .intermediate: return 2
        case .advanced: return 3
        }
    }

    static func chooseFocus(goal: TrainingGoal, recent: [String], rng: inout SeededGenerator) -> TrainingFocus {
        let rotation: [TrainingFocus]
        switch goal {
        case .strength: rotation = [.lower, .upper, .fullBody, .lower, .upper, .engine]
        case .conditioning: rotation = [.engine, .fullBody, .lower, .engine, .upper]
        case .fatBurn: rotation = [.engine, .fullBody, .engine, .lower, .upper]
        case .athletic: rotation = [.fullBody, .lower, .engine, .upper]
        }
        let recentFocus = recent.compactMap(TrainingFocus.init(rawValue:))
        let last = recentFocus.first
        let lastTwo = Set(recentFocus.prefix(2))
        let notLast = rotation.filter { $0 != last }
        let fresh = notLast.filter { !lastTwo.contains($0) }
        let pool = fresh.isEmpty ? (notLast.isEmpty ? rotation : notLast) : fresh
        return pool.randomElement(using: &rng) ?? .fullBody
    }

    static func baseTarget(_ id: String) -> RepTarget {
        guard let ex = ExerciseLibrary.exercise(id) else { return .reps(10) }
        switch ex.measure {
        case .seconds: return .seconds(30)
        case .meters: return .meters(200)
        case .reps: return .reps(baseReps[id] ?? 10)
        }
    }

    static func makeWOD(ids: [String], minutes: Int, goal: TrainingGoal, rng: inout SeededGenerator) -> WorkoutPart {
        let options: [FormatKind]
        switch goal {
        case .strength: options = [.emom, .amrap, .forTime]
        case .conditioning: options = [.amrap, .forTime, .emom, .intervals]
        case .fatBurn: options = [.intervals, .amrap, .intervals, .emom]
        case .athletic: options = [.amrap, .forTime, .emom, .intervals]
        }
        let kind = options.randomElement(using: &rng) ?? .amrap
        let base = ids.map { WorkoutItem(exerciseID: $0, target: baseTarget($0), load: nil) }

        switch kind {
        case .emom:
            let count = max(1, base.count)
            let rounds = max(2, minutes / count)
            let items = base.map { item -> WorkoutItem in
                var copy = item
                copy.target = item.target.emomScaled
                return copy
            }
            return WorkoutPart(title: "WOD", format: .emom(minutes: rounds * count, every: 60), items: items)
        case .forTime:
            let roundSeconds = base.reduce(0.0) { total, item in
                let exercise = ExerciseLibrary.exercise(item.exerciseID)
                return total + item.target.estimatedSeconds(perSide: exercise?.perSide ?? false,
                                                            secondsPerRep: exercise?.secondsPerRep ?? 2.8)
            }
            let rounds = max(2, min(8, Int((Double(minutes * 60) * 0.8 / max(roundSeconds, 30)).rounded())))
            return WorkoutPart(title: "WOD", format: .forTime(rounds: rounds, capMinutes: minutes), items: base)
        case .intervals:
            let work = goal == .fatBurn ? 30 : 40
            let rest = goal == .fatBurn ? 15 : 20
            let holds = base.reduce(0) { $0 + (ExerciseLibrary.exercise($1.exerciseID)?.perSide == true ? 2 : 1) }
            let rounds = max(1, minutes * 60 / (max(1, holds) * (work + rest)))
            let items = base.map { WorkoutItem(exerciseID: $0.exerciseID, target: .seconds(work), load: $0.load) }
            return WorkoutPart(title: "WOD", format: .intervals(work: work, rest: rest, rounds: rounds), items: items)
        default:
            return WorkoutPart(title: "WOD", format: .amrap(minutes: minutes), items: base)
        }
    }
}

private extension RepTarget {
    /// Fewer reps when each movement has to fit inside a single minute.
    var emomScaled: RepTarget {
        switch self {
        case .reps(let n): return n <= 3 ? self : .reps(max(3, Int((Double(n) * 0.7).rounded())))
        case .seconds(let s): return .seconds(min(s, 40))
        case .meters(let m): return .meters(min(m, 150))
        }
    }
}
