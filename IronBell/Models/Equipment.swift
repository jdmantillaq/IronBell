import Foundation

/// Equipment (other than kettlebells) the athlete may have at home.
enum Gear: String, CaseIterable, Codable, Identifiable, Hashable {
    case dumbbells
    case pullUpBar
    case openBar
    case jumpRope
    case box
    case bench
    case resistanceBand
    case mat
    case runningSpace

    var id: String { rawValue }

    var name: String {
        switch self {
        case .dumbbells: return "Dumbbells"
        case .pullUpBar: return "Doorway or indoor pull-up bar"
        case .openBar: return "Bar with room to swing"
        case .jumpRope: return "Jump rope"
        case .box: return "Plyo box"
        case .bench: return "Bench or sturdy step"
        case .resistanceBand: return "Resistance band"
        case .mat: return "Exercise mat"
        case .runningSpace: return "Space to run outside"
        }
    }

    var icon: String {
        switch self {
        case .dumbbells: return "dumbbell.fill"
        case .pullUpBar: return "door.left.hand.open"
        case .openBar: return "figure.play"
        case .jumpRope: return "figure.jumprope"
        case .box: return "square.stack.3d.up.fill"
        case .bench: return "rectangle.split.3x1.fill"
        case .resistanceBand: return "infinity"
        case .mat: return "figure.yoga"
        case .runningSpace: return "figure.run"
        }
    }

    var detail: String {
        switch self {
        case .dumbbells: return "Stands in for a kettlebell when you don't have one"
        case .pullUpBar: return "Low bar with little room around it. Unlocks bent-knee pull-ups and strict knee raises"
        case .openBar: return "Rig, park or tall bar. Adds toes-to-bar and other swinging moves (also counts as a pull-up bar)"
        case .jumpRope: return "Single and double unders"
        case .box: return "Stable enough to jump onto. Box jumps, plus everything a bench allows"
        case .bench: return "Knee height, for step-ups, Bulgarian split squats and dips"
        case .resistanceBand: return "Pull-aparts and band rows"
        case .mat: return "Floor work and core"
        case .runningSpace: return "Adds runs to workouts"
        }
    }
}

/// What an exercise needs in order to be performed.
enum Requirement: String, Codable, Hashable, CaseIterable {
    case kettlebell
    case kettlebellPair
    case pullUpBar
    /// A bar with space in front, behind and below for kipping and straight-leg work.
    case openBar
    case jumpRope
    /// A plyo box that is safe to jump onto.
    case box
    /// A stable, roughly knee-height surface to step on or rest a foot or hands on.
    case bench
    case resistanceBand
    case runningSpace

    var name: String {
        switch self {
        case .kettlebell: return "Kettlebell"
        case .kettlebellPair: return "2 Kettlebells"
        case .pullUpBar: return "Pull-up bar"
        case .openBar: return "Bar with room to swing"
        case .jumpRope: return "Jump rope"
        case .box: return "Plyo box"
        case .bench: return "Bench"
        case .resistanceBand: return "Band"
        case .runningSpace: return "Running space"
        }
    }

    var icon: String {
        switch self {
        case .kettlebell, .kettlebellPair: return "scalemass.fill"
        case .pullUpBar, .openBar: return "figure.play"
        case .jumpRope: return "figure.jumprope"
        case .box: return "square.stack.3d.up.fill"
        case .bench: return "rectangle.split.3x1.fill"
        case .resistanceBand: return "infinity"
        case .runningSpace: return "figure.run"
        }
    }
}

struct KettlebellEntry: Codable, Hashable, Identifiable {
    var id: UUID = UUID()
    var weightKg: Double
    var count: Int = 1
}

enum WeightUnit: String, Codable, CaseIterable, Identifiable {
    case kg
    case lb

    var id: String { rawValue }

    static let kgPerLb = 0.45359237

    func format(_ kg: Double) -> String {
        switch self {
        case .kg:
            if kg.rounded() == kg { return "\(Int(kg)) kg" }
            return String(format: "%.1f kg", kg)
        case .lb:
            return "\(Int((kg / Self.kgPerLb).rounded())) lb"
        }
    }

    /// Common competition / cast-iron kettlebell sizes, stored in kilograms.
    var presetsKg: [Double] {
        switch self {
        case .kg:
            return [4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 44, 48]
        case .lb:
            return [10, 15, 20, 25, 30, 35, 40, 45, 50, 53, 55, 60, 62, 70, 80, 88, 97, 106]
                .map { $0 * Self.kgPerLb }
        }
    }
}
