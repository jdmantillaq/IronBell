import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    @Environment(ProfileStore.self) private var store

    private var alternatives: [Exercise] {
        (ExerciseLibrary.substitutes[exercise.id] ?? []).compactMap(ExerciseLibrary.exercise)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero

                Text(exercise.summary)
                    .font(.body)
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    Chip(text: exercise.category.name, icon: exercise.category.icon, color: .ember)
                    Chip(text: ["Beginner", "Intermediate", "Advanced"][max(0, min(2, exercise.difficulty - 1))])
                    if exercise.perSide { Chip(text: "Each side", icon: "arrow.left.arrow.right") }
                    if exercise.usesKettlebell && exercise.defaultLoad != .none {
                        Chip(text: "\(exercise.defaultLoad.name) bell", icon: "scalemass")
                    }
                }

                safetyNotes

                section("Muscles worked") {
                    FlowChips(items: exercise.muscles.map(\.name))
                }

                section("Equipment") {
                    if exercise.requirements.isEmpty {
                        Label("Bodyweight. No equipment needed", systemImage: "figure.stand")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(exercise.requirements).sorted { $0.rawValue < $1.rawValue }, id: \.self) { req in
                            let has = store.profile.available.contains(req)
                            HStack {
                                Label(req.name, systemImage: req.icon)
                                Spacer()
                                Image(systemName: has ? "checkmark.circle.fill" : "xmark.circle")
                                    .foregroundStyle(has ? Color.green : Color.secondary)
                            }
                        }
                    }
                }

                section("How to do it") {
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.onEmber)
                                .frame(width: 26, height: 26)
                                .background(Color.ember, in: Circle())
                            Text(step)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                section("Coaching cues") {
                    ForEach(exercise.cues, id: \.self) { cue in
                        Label(cue, systemImage: "checkmark.circle.fill")
                            .symbolRenderingMode(.multicolor)
                    }
                }

                section("Common mistakes") {
                    ForEach(exercise.mistakes, id: \.self) { mistake in
                        Label {
                            Text(mistake)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        }
                    }
                }

                if !alternatives.isEmpty {
                    section("Alternatives") {
                        ForEach(alternatives) { alt in
                            NavigationLink {
                                ExerciseDetailView(exercise: alt)
                            } label: {
                                ExerciseRow(exercise: alt, available: store.profile.canDo(alt))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color.black)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Suggested weight from the athlete's bells (within safe limits), or a caution when the move or the
    /// bells are too much for their level.
    @ViewBuilder
    private var safetyNotes: some View {
        let profile = store.profile
        let unit = profile.unit
        if exercise.difficulty > LoadSafety.maxDifficulty(for: profile.level) {
            caution("This is an advanced movement. Workouts swap it for an easier alternative until you set your level higher. Learn it with a coach first.")
        }
        if exercise.usesKettlebell && exercise.defaultLoad != .none {
            let limit = LoadSafety.maxKg(for: exercise, level: profile.level) - 0.5
            let limitText = exercise.usesPair ? "2 × \(unit.format(limit))" : unit.format(limit)
            if let weight = profile.safeWeight(for: exercise, load: exercise.defaultLoad) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "scalemass.fill").foregroundStyle(Color.ember)
                        Text("Suggested from your bells: ")
                            .foregroundStyle(.secondary)
                        + Text(exercise.usesPair ? "2 × \(unit.format(weight))" : unit.format(weight))
                            .bold()
                    }
                    Text("Workouts won't go above \(limitText) for this move at your level. If you can't keep good form, go lighter.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .card(padding: 12)
            } else if profile.ownsOnlyTooHeavyBells(for: exercise) {
                caution("Your bells are too heavy for this move at your level (recommended up to \(limitText)). Workouts will swap it for a bodyweight alternative until you add a lighter bell.")
            }
        }
    }

    private func caution(_ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
        }
        .font(.subheadline)
        .card(padding: 12)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Looping form demonstration of the movement.
            ExerciseAnimationView(exercise: exercise)
                .frame(maxWidth: .infinity)
                .frame(height: 230)
                .padding(.top, 12)
            HStack {
                Text(exercise.name)
                    .font(.title.bold())
                    .foregroundStyle(.white)
                Spacer()
                Chip(text: "Form demo", icon: "play.circle.fill", color: .ember)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(RadialGradient(colors: [Color.ember.opacity(0.22), .clear],
                                             center: .top, startRadius: 0, endRadius: 260))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(Color.ember.opacity(0.35), lineWidth: 1)
                )
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title)
            content()
        }
        .card()
    }
}

/// Wrapping row of chips.
struct FlowChips: View {
    let items: [String]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.cardRaised, in: Capsule())
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
