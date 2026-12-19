import Foundation

enum ExerciseCategory: String, CaseIterable, Codable, Identifiable {
    case ballistic
    case squat
    case hinge
    case press
    case pull
    case core
    case carry
    case cardio
    case mobility
    /// Single-leg control work that strengthens the knees and ankles.
    case balance

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ballistic: return "Ballistics"
        case .squat: return "Squat & Lunge"
        case .hinge: return "Hinge"
        case .press: return "Press & Push"
        case .pull: return "Pull"
        case .core: return "Core"
        case .carry: return "Carry"
        case .cardio: return "Cardio"
        case .mobility: return "Mobility"
        case .balance: return "Balance"
        }
    }

    var icon: String {
        switch self {
        case .ballistic: return "bolt.fill"
        case .squat: return "figure.strengthtraining.functional"
        case .hinge: return "figure.cross.training"
        case .press: return "arrow.up.circle.fill"
        case .pull: return "arrow.down.circle.fill"
        case .core: return "figure.core.training"
        case .carry: return "figure.walk"
        case .cardio: return "heart.fill"
        case .mobility: return "figure.flexibility"
        case .balance: return "figure.stand"
        }
    }
}

enum Muscle: String, CaseIterable, Codable {
    case glutes, hamstrings, quads, calves, core, obliques, lowerBack
    case lats, upperBack, shoulders, chest, triceps, biceps, forearms, heart

    var name: String {
        switch self {
        case .glutes: return "Glutes"
        case .hamstrings: return "Hamstrings"
        case .quads: return "Quads"
        case .calves: return "Calves"
        case .core: return "Core"
        case .obliques: return "Obliques"
        case .lowerBack: return "Lower back"
        case .lats: return "Lats"
        case .upperBack: return "Upper back"
        case .shoulders: return "Shoulders"
        case .chest: return "Chest"
        case .triceps: return "Triceps"
        case .biceps: return "Biceps"
        case .forearms: return "Grip"
        case .heart: return "Cardio"
        }
    }
}

enum MeasureType: String, Codable {
    case reps
    case seconds
    case meters
}

enum Load: String, Codable {
    case none
    case light
    case medium
    case heavy

    var name: String {
        switch self {
        case .none: return "Bodyweight"
        case .light: return "Light"
        case .medium: return "Medium"
        case .heavy: return "Heavy"
        }
    }
}

struct Exercise: Identifiable, Hashable {
    let id: String
    let name: String
    let category: ExerciseCategory
    let requirements: Set<Requirement>
    let muscles: [Muscle]
    let difficulty: Int
    let measure: MeasureType
    let perSide: Bool
    let defaultLoad: Load
    let icon: String
    let summary: String
    let steps: [String]
    let cues: [String]
    let mistakes: [String]

    init(
        id: String,
        name: String,
        category: ExerciseCategory,
        requires: Set<Requirement> = [],
        muscles: [Muscle],
        difficulty: Int = 1,
        measure: MeasureType = .reps,
        perSide: Bool = false,
        load: Load = .none,
        icon: String,
        summary: String,
        steps: [String],
        cues: [String],
        mistakes: [String]
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.requirements = requires
        self.muscles = muscles
        self.difficulty = difficulty
        self.measure = measure
        self.perSide = perSide
        self.defaultLoad = load
        self.icon = icon
        self.summary = summary
        self.steps = steps
        self.cues = cues
        self.mistakes = mistakes
    }

    var usesKettlebell: Bool {
        requirements.contains(.kettlebell) || requirements.contains(.kettlebellPair)
    }

    var usesPair: Bool { requirements.contains(.kettlebellPair) }

    /// Typical time for one rep (one side, for one-sided moves), used to plan workout durations.
    /// Most movements take about 3 s; a Turkish get-up is a slow grind of roughly 30 s per side.
    var secondsPerRep: Double {
        id == "tgu" ? 30 : 2.8
    }

    var isBodyweight: Bool { requirements.isEmpty }

    static func == (lhs: Exercise, rhs: Exercise) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
