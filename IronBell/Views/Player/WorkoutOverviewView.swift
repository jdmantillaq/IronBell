import SwiftUI

/// The plan screen of workout mode. Shown before the workout starts, and again after every
/// block (warm-up, main parts, cool-down) with finished blocks ticked off and the next one highlighted.
struct WorkoutOverviewView<Footer: View>: View {
    let workout: ResolvedWorkout
    let unit: WeightUnit
    /// Results of the blocks finished so far, in order. Empty before the workout starts.
    let results: [PartResult]
    let onClose: () -> Void
    @ViewBuilder let footer: () -> Footer

    private var isInProgress: Bool { !results.isEmpty }
    /// Index of the block that comes next.
    private var nextIndex: Int { results.count }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                        .background(Color.cardRaised, in: Circle())
                }
                .foregroundStyle(.white)
                .accessibilityLabel(isInProgress ? "End workout" : "Close")
                Spacer()
            }
            .padding(.top, 8)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        stats
                        if !isInProgress {
                            if !workout.requirements.isEmpty { equipment }
                            preparation
                        }
                        structure
                    }
                    .padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
                .onAppear {
                    // Bring the upcoming block into view on long workouts.
                    if isInProgress { proxy.scrollTo(nextIndex, anchor: .center) }
                }
            }

            footer()
                .padding(.vertical, 8)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Sections

    @ViewBuilder
    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let last = results.last {
                Label("\(last.title.uppercased()) COMPLETE", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.ember)
                    .tracking(1.5)
                Text(workout.name)
                    .font(.largeTitle.bold())
                Text(last.scoreText)
                    .foregroundStyle(.secondary)
            } else {
                Text("WORKOUT MODE")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.ember)
                    .tracking(1.5)
                Text(workout.name)
                    .font(.largeTitle.bold())
                if !workout.workout.tagline.isEmpty {
                    Text(workout.workout.tagline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var stats: some View {
        if isInProgress {
            let time = results.reduce(0) { $0 + $1.duration }
            let reps = results.reduce(0) { $0 + $1.reps }
            HStack(spacing: 10) {
                StatTile(value: "\(results.count)/\(workout.parts.count)", label: "Blocks done", icon: "checkmark.circle.fill")
                StatTile(value: Fmt.clock(time), label: "Time so far", icon: "clock.fill")
                StatTile(value: "\(reps)", label: "Reps", icon: "repeat")
            }
        } else {
            HStack(spacing: 10) {
                StatTile(value: "\(workout.estimatedMinutes) min", label: "Duration", icon: "clock.fill")
                StatTile(value: "\(workout.exerciseIDs.count)", label: "Exercises", icon: "figure.strengthtraining.functional")
                StatTile(value: "\(workout.parts.count)", label: "Blocks", icon: "square.stack.3d.up.fill")
            }
        }
    }

    private var equipment: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Equipment")
            EquipmentChips(items: workout.requirements.sorted { $0.rawValue < $1.rawValue })
        }
    }

    private var preparation: some View {
        let warmUp = workout.parts.first { RoutineStage(rawValue: $0.title) == .warmUp }
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: "figure.walk.motion")
                .font(.title3)
                .foregroundStyle(Color.ember)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text("Before you start")
                    .font(.headline)
                Text(warmUp.map { "You'll begin with a guided \(minutes($0))-minute warm-up. " } ?? ""
                     + "Clear some floor space, have water nearby and set out your equipment. "
                     + "The app moves you through every exercise and rest on its own. "
                     + "Suggested weights are a ceiling, not a target: go lighter if your form slips, and stop if anything hurts.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }

    private var structure: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: isInProgress ? "Your plan" : "Structure")
            ForEach(Array(workout.parts.enumerated()), id: \.element.id) { index, part in
                PartOverviewRow(number: index + 1, part: part, unit: unit, minutes: minutes(part),
                                status: status(of: index))
                    .id(index)
            }
        }
    }

    private func status(of index: Int) -> PartOverviewRow.Status {
        if index < results.count { return .done(results[index]) }
        if index == nextIndex && isInProgress { return .next }
        return .upcoming
    }

    private func minutes(_ part: ResolvedPart) -> Int {
        max(1, Int((part.estimatedSeconds / 60).rounded()))
    }
}

private struct PartOverviewRow: View {
    enum Status {
        case done(PartResult)
        case next
        case upcoming
    }

    let number: Int
    let part: ResolvedPart
    let unit: WeightUnit
    let minutes: Int
    let status: Status

    private var stage: RoutineStage? { RoutineStage(rawValue: part.title) }

    private var isDone: Bool {
        if case .done = status { return true }
        return false
    }

    private var isNext: Bool {
        if case .next = status { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                badge
                VStack(alignment: .leading, spacing: 2) {
                    if isNext {
                        Text("UP NEXT")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(Color.ember)
                            .tracking(1)
                    }
                    Text(part.title)
                        .font(.headline)
                        .strikethrough(isDone, color: .secondary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if case .done(let result) = status {
                    Text(Fmt.clock(result.duration))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Chip(text: "\(minutes) min", icon: "clock")
                }
            }
            // Finished blocks collapse to their summary line; what's still ahead lists every exercise.
            if !isDone {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(part.items) { item in
                        HStack(spacing: 10) {
                            ExerciseIcon(exercise: item.exercise, size: 28)
                            Text(item.exercise.name)
                                .font(.subheadline)
                                .lineLimit(1)
                            Spacer()
                            if part.showsTargets {
                                Text(item.targetLabel)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .card(padding: 14)
        .opacity(isDone ? 0.6 : 1)
        .overlay {
            if isNext {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.ember, lineWidth: 2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isDone ? "Completed" : isNext ? "Up next" : "")
    }

    @ViewBuilder
    private var badge: some View {
        if isDone {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Color.ember)
        } else {
            Text(String(format: "%02d", number))
                .font(.subheadline.weight(.heavy).monospacedDigit())
                .foregroundStyle(isNext ? Color.ember : .secondary)
        }
    }

    private var subtitle: String {
        if case .done(let result) = status { return result.scoreText }
        switch stage {
        case .warmUp: return "Mobility and activation"
        case .balance: return "Knee and ankle stability"
        case .coolDown: return "Guided stretching and recovery"
        case nil: return part.format.shortName
        }
    }
}

/// Wrapping row of equipment chips with icons.
private struct EquipmentChips: View {
    let items: [Requirement]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items, id: \.self) { item in
                Chip(text: item.name, icon: item.icon)
            }
        }
    }
}
