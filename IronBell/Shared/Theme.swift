import SwiftUI

extension ShapeStyle where Self == Color {
    static var ember: Color { Color(red: 1.0, green: 0.45, blue: 0.15) }
    static var emberDeep: Color { Color(red: 0.85, green: 0.22, blue: 0.10) }
    static var card: Color { Color(white: 0.11) }
    static var cardRaised: Color { Color(white: 0.17) }
}

extension LinearGradient {
    static var emberGradient: LinearGradient {
        LinearGradient(colors: [.ember, .emberDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct CardBackground: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        modifier(CardBackground(padding: padding))
    }
}

struct Chip: View {
    let text: String
    var icon: String? = nil
    var color: Color = .secondary

    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon) }
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .foregroundStyle(color)
        .background(color.opacity(0.15), in: Capsule())
    }
}

struct DifficultyBars: View {
    let level: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(i <= level ? Color.ember : Color.white.opacity(0.2))
                    .frame(width: 4, height: CGFloat(6 + i * 3))
            }
        }
        .frame(height: 15, alignment: .bottom)
        .accessibilityLabel("Difficulty \(level) of 3")
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient.emberGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct ExerciseIcon: View {
    let exercise: Exercise
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: exercise.icon)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(Color.ember)
            .frame(width: size, height: size)
            .background(Color.ember.opacity(0.15), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let icon {
                Image(systemName: icon).foregroundStyle(Color.ember).font(.subheadline)
            }
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.cardRaised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.caption.weight(.bold))
            .foregroundStyle(.secondary)
            .tracking(1)
    }
}
