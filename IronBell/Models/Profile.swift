import Foundation
import Observation

enum TrainingGoal: String, Codable, CaseIterable, Identifiable {
    case strength
    case conditioning
    case fatBurn
    case athletic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .strength: return "Build strength"
        case .conditioning: return "Engine & conditioning"
        case .fatBurn: return "Burn fat"
        case .athletic: return "All-round athlete"
        }
    }

    var subtitle: String {
        switch self {
        case .strength: return "Heavier bells, lower reps, more rest"
        case .conditioning: return "AMRAPs, EMOMs and chippers to build your engine"
        case .fatBurn: return "High-intensity intervals that keep your heart rate up"
        case .athletic: return "A mix of strength, power and conditioning"
        }
    }

    var icon: String {
        switch self {
        case .strength: return "scalemass.fill"
        case .conditioning: return "heart.circle.fill"
        case .fatBurn: return "flame.fill"
        case .athletic: return "figure.cross.training"
        }
    }
}

enum FitnessLevel: String, Codable, CaseIterable, Identifiable {
    case beginner
    case intermediate
    case advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: return "Beginner"
        case .intermediate: return "Intermediate"
        case .advanced: return "Advanced"
        }
    }

    var subtitle: String {
        switch self {
        case .beginner: return "New to kettlebells or getting back into training"
        case .intermediate: return "Comfortable with swings, squats and presses"
        case .advanced: return "Snatches, get-ups and heavy doubles are your thing"
        }
    }

    /// Volume multiplier applied to reps and work durations.
    var multiplier: Double {
        switch self {
        case .beginner: return 0.75
        case .intermediate: return 1.0
        case .advanced: return 1.25
        }
    }
}

struct Profile: Codable, Equatable {
    var hasOnboarded = false
    var goal: TrainingGoal = .conditioning
    var level: FitnessLevel = .intermediate
    var unit: WeightUnit = .kg
    var trainingDaysPerWeek = 4
    var sessionMinutes = 30
    var kettlebells: [KettlebellEntry] = [KettlebellEntry(weightKg: 16, count: 1)]
    var gear: Set<Gear> = [.mat]
    /// Adjusted by post-workout feedback ("too easy" / "too hard"), like an adaptive coach.
    var intensity: Double = 1.0
    var voiceCues = true
    var haptics = true

    var effectiveIntensity: Double { level.multiplier * intensity }

    /// Everything the athlete can currently do, derived from their equipment.
    var available: Set<Requirement> {
        var set: Set<Requirement> = []
        if !kettlebells.isEmpty { set.insert(.kettlebell) }
        if kettlebells.contains(where: { $0.count >= 2 }) { set.insert(.kettlebellPair) }
        if gear.contains(.dumbbells) {
            // Dumbbells can stand in for most kettlebell movements.
            set.insert(.kettlebell)
            set.insert(.kettlebellPair)
        }
        if gear.contains(.pullUpBar) { set.insert(.pullUpBar) }
        if gear.contains(.openBar) {
            // An open bar does everything a doorway bar does, plus swinging work.
            set.insert(.pullUpBar)
            set.insert(.openBar)
        }
        if gear.contains(.jumpRope) { set.insert(.jumpRope) }
        if gear.contains(.box) {
            // A plyo box is also a stable surface for step-ups, split squats and dips.
            set.insert(.box)
            set.insert(.bench)
        }
        if gear.contains(.bench) { set.insert(.bench) }
        if gear.contains(.resistanceBand) { set.insert(.resistanceBand) }
        if gear.contains(.runningSpace) { set.insert(.runningSpace) }
        return set
    }

    func canDo(_ exercise: Exercise) -> Bool {
        exercise.requirements.isSubset(of: available)
    }

    /// Picks a kettlebell from the athlete's collection for a given load.
    func suggestedWeight(for load: Load, pair: Bool) -> Double? {
        guard load != .none else { return nil }
        let pool = kettlebells.filter { pair ? $0.count >= 2 : $0.count >= 1 }.map(\.weightKg)
        let weights = Array(Set(pool)).sorted()
        guard !weights.isEmpty else { return nil }
        switch load {
        case .none: return nil
        case .light: return weights[0]
        case .medium: return weights[(weights.count - 1) / 2]
        case .heavy: return weights[weights.count - 1]
        }
    }

    var equipmentSummary: String {
        var parts: [String] = []
        let bells = kettlebells.reduce(0) { $0 + $1.count }
        if bells > 0 { parts.append("\(bells) kettlebell\(bells == 1 ? "" : "s")") }
        let others = gear.filter { $0 != .mat }.count
        if others > 0 { parts.append("\(others) other") }
        return parts.isEmpty ? "Bodyweight only" : parts.joined(separator: " · ")
    }
}

@Observable
final class ProfileStore {
    var profile: Profile {
        didSet { save() }
    }

    private static let key = "ironbell.profile.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(Profile.self, from: data) {
            profile = decoded
        } else {
            profile = Profile()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
