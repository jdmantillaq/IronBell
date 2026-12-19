import Foundation

enum Fmt {
    static func activeEnergy(_ kcal: Double) -> String {
        "\(kcal.formatted(.number.precision(.fractionLength(1)))) kcal"
    }

    /// mm:ss (or h:mm:ss) for a duration in seconds.
    static func clock(_ t: TimeInterval) -> String {
        let total = max(0, Int(t.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    /// Clock for a countdown: rounds up so "0:01" shows until the very end.
    static func countdown(_ t: TimeInterval) -> String {
        clock(ceil(max(0, t)))
    }

    static func minutes(_ t: TimeInterval) -> String {
        let m = Int((t / 60).rounded())
        return "\(m) min"
    }

    static func volume(_ kg: Double, unit: WeightUnit) -> String {
        let value = unit == .kg ? kg : kg / WeightUnit.kgPerLb
        if value >= 10_000 { return String(format: "%.1fk ", value / 1000) + unit.rawValue }
        return "\(Int(value.rounded())) \(unit.rawValue)"
    }
}
