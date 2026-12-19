import SwiftUI

struct WorkoutPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ProfileStore.self) private var store
    @State private var engine: WorkoutEngine
    @State private var confirmEnd = false

    init(workout: ResolvedWorkout) {
        _engine = State(initialValue: WorkoutEngine(workout: workout))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch engine.phase {
            case .finished:
                WorkoutSummaryView(engine: engine) { dismiss() }
            case .partComplete:
                PartCompleteView(engine: engine) { confirmEnd = true }
            default:
                activeView
            }

            if engine.phase == .countdown {
                CountdownOverlay(value: engine.countdownValue, title: engine.part.title,
                                 subtitle: engine.part.format.shortName) {
                    engine.pause()
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: engine.phase)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            engine.cues.voiceEnabled = store.profile.voiceCues
            engine.cues.hapticsEnabled = store.profile.haptics
            engine.cues.activate()
        }
        .task {
            engine.setBodyMassKg(await HealthHistory.latestBodyMassKg())
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            engine.stop()
        }
        .confirmationDialog("End workout?", isPresented: $confirmEnd, titleVisibility: .visible) {
            if !engine.results.isEmpty || engine.phase == .running || engine.phase == .paused {
                Button("Finish and save") { engine.endWorkout() }
            }
            Button("Discard workout", role: .destructive) {
                engine.stop()
                dismiss()
            }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("You can save the work you've done so far, or discard it.")
        }
        .statusBarHidden(engine.phase == .running)
    }

    // MARK: - Active

    private var activeView: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 8)
            clock
            Label("Est. active · \(Fmt.activeEnergy(engine.estimatedActiveKcal))", systemImage: "flame.fill")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.ember)
                .accessibilityLabel("Estimated active energy")
                .accessibilityValue(Fmt.activeEnergy(engine.estimatedActiveKcal))
                .padding(.bottom, 4)
            Spacer(minLength: 8)
            currentCard
            upNext
            controls
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var topBar: some View {
        HStack {
            Button {
                if engine.phase == .running { engine.pause() }
                confirmEnd = true
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 40, height: 40)
                    .background(Color.cardRaised, in: Circle())
            }
            .foregroundStyle(.white)

            Spacer()

            VStack(spacing: 2) {
                Text(engine.part.title.uppercased())
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.ember)
                    .tracking(1)
                Text(engine.part.format.shortName)
                    .font(.subheadline.weight(.semibold))
            }

            Spacer()

            Text("\(engine.partIndex + 1)/\(engine.workout.parts.count)")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 40, height: 40)
        }
        .padding(.top, 8)
    }

    private var clock: some View {
        let isRest = engine.currentStep?.kind == .rest
        let tint: Color = isRest ? .rest : .ember

        return ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 14)
            Circle()
                .trim(from: 0, to: engine.progress)
                .stroke(tint, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.1), value: engine.progress)

            VStack(spacing: 6) {
                Text(engine.mainClockLabel)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .tracking(1)
                Text(engine.mainClockCountsDown ? Fmt.countdown(engine.mainClock) : Fmt.clock(engine.mainClock))
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                if !engine.roundLabel.isEmpty {
                    Text(engine.roundLabel)
                        .font(.headline)
                        .foregroundStyle(tint)
                }
                if engine.part.format.kind == .forTime, let remaining = engine.partRemaining {
                    Text("Cap in \(Fmt.countdown(remaining))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        // Keep the clock readable; the exercise animation gives up space first on short screens.
        .frame(minHeight: 170, maxHeight: 228)
        .frame(maxWidth: 228)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var currentCard: some View {
        if let step = engine.currentStep {
            if step.kind == .rest {
                VStack(spacing: 8) {
                    Text(step.isSideSwitch ? "SWITCH SIDES" : "REST")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(Color.rest)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    if let nextStep = engine.upcoming.first, let next = nextStep.item {
                        // Preview the next movement so the athlete can rehearse it while resting.
                        ExerciseAnimationView(exercise: next.exercise, isAnimating: engine.phase == .running)
                            .mirrored(for: nextStep.side)
                            .id(nextStep.id)
                            .frame(maxWidth: .infinity, minHeight: 64, maxHeight: 196)
                        Text("Next: \(next.exercise.name)" + (nextStep.side.map { " · \($0.title)" } ?? ""))
                            .font(.headline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .card(padding: 20)
            } else if let item = step.item {
                VStack(spacing: 12) {
                    ExerciseAnimationView(exercise: item.exercise, isAnimating: engine.phase == .running || engine.phase == .ready)
                        .mirrored(for: step.side)
                        .frame(maxWidth: .infinity, minHeight: 72, maxHeight: 216)
                        .background(Color.cardRaised.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(alignment: .topLeading) {
                            if let side = step.side { SideBadge(side: side).padding(8) }
                        }
                        .id(step.id)
                        .transition(.opacity)
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.exercise.name)
                                .font(.title2.bold())
                                .lineLimit(2)
                                .minimumScaleFactor(0.7)
                            HStack(spacing: 8) {
                                if engine.part.showsTargets {
                                    Text(step.targetLabel)
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(Color.ember)
                                } else if RoutineStage(rawValue: engine.part.title) != nil {
                                    Text(item.exercise.cues.first ?? item.exercise.summary)
                                        .font(.headline)
                                        .foregroundStyle(Color.ember)
                                } else {
                                    Text(item.exercise.measure == .seconds ? "Hold steady" : "Max quality reps")
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(Color.ember)
                                }
                                if let w = item.weightKg {
                                    Chip(text: item.exercise.usesPair ? "2 × \(store.profile.unit.format(w))" : store.profile.unit.format(w),
                                         icon: "scalemass.fill")
                                }
                            }
                            if RoutineStage(rawValue: engine.part.title) == nil, let cue = item.exercise.cues.first {
                                Text(cue)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }
                .card(padding: 14)
            }
        }
    }

    /// Always occupies the space of a header plus two rows, so the layout above doesn't jump
    /// when fewer exercises remain (e.g. on the last interval).
    private var upNext: some View {
        let next = Array(engine.upcoming.filter { $0.kind == .work && $0.item != nil }.prefix(2))
        return VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: next.isEmpty ? "Last one" : "Up next")
            ForEach(0..<2, id: \.self) { index in
                if index < next.count, let item = next[index].item {
                    let nextStep = next[index]
                    HStack {
                        Image(systemName: item.exercise.icon)
                            .foregroundStyle(.secondary)
                            .frame(width: 24)
                        Text(item.exercise.name)
                            .font(.subheadline)
                            .lineLimit(1)
                        if let side = nextStep.side, side != .both {
                            Text(side == .left ? "L" : "R")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(Color.ember)
                                .accessibilityLabel(side.title)
                        }
                        Spacer()
                        if engine.part.showsTargets {
                            Text(nextStep.targetLabel)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                } else if index == 0 && next.isEmpty {
                    Label("Finish strong", systemImage: "flag.checkered")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    // Invisible placeholder row that keeps the section height stable.
                    Text(" ").font(.subheadline).hidden()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
    }

    private var controls: some View {
        HStack(spacing: 14) {
            switch engine.phase {
            case .ready:
                Button {
                    engine.begin()
                } label: {
                    Label(engine.partIndex == 0 ? "Start workout" : "Start", systemImage: "play.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
            case .paused:
                Button {
                    engine.skipPart()
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.title3)
                        .frame(width: 60, height: 56)
                        .background(Color.cardRaised, in: RoundedRectangle(cornerRadius: 16))
                }
                .foregroundStyle(.white)
                .accessibilityLabel("End this part")
                Button {
                    engine.resume()
                } label: {
                    Label("Resume", systemImage: "play.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
            default:
                Button {
                    engine.pause()
                } label: {
                    Image(systemName: "pause.fill")
                        .font(.title3)
                        .frame(width: 60, height: 56)
                        .background(Color.cardRaised, in: RoundedRectangle(cornerRadius: 16))
                }
                .foregroundStyle(.white)
                .accessibilityLabel("Pause")

                if engine.canAdvanceManually {
                    Button {
                        engine.completeStep()
                    } label: {
                        Label(engine.advanceTitle, systemImage: engine.advanceTitle == "Done" ? "checkmark" : "forward.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else {
                    Text("Finish your reps, then rest until the beep")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .padding(.top, 4)
    }
}

// MARK: - Countdown

struct CountdownOverlay: View {
    let value: Int
    let title: String
    let subtitle: String
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.92).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(title.uppercased())
                    .font(.headline)
                    .foregroundStyle(Color.ember)
                    .tracking(2)
                Text(subtitle)
                    .font(.title3.weight(.semibold))
                Text("\(max(value, 0))")
                    .font(.system(size: 140, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: value)
                Text("Get ready")
                    .foregroundStyle(.secondary)
                Button("Cancel", action: onCancel)
                    .padding(.top, 24)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Between parts

struct PartCompleteView: View {
    let engine: WorkoutEngine
    let onEnd: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 60))
                .foregroundStyle(Color.ember)
            if let last = engine.results.last {
                VStack(spacing: 6) {
                    Text("\(last.title) complete")
                        .font(.title.bold())
                    Text(last.scoreText)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }

            if let next = engine.nextPart {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Up next")
                    HStack {
                        Text(next.title).font(.title2.bold())
                        Spacer()
                        Chip(text: next.format.shortName, icon: next.format.kind.icon, color: .ember)
                    }
                    Text(next.format.explanation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ForEach(next.items) { item in
                        HStack {
                            Text(item.exercise.name)
                            Spacer()
                            if next.showsTargets {
                                Text(item.targetLabel).foregroundStyle(.secondary)
                            }
                        }
                        .font(.subheadline)
                    }
                }
                .card()
            }
            Spacer()
            Button {
                engine.startNextPart()
            } label: {
                Label("Start \(engine.nextPart?.title ?? "next part")", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("End workout", action: onEnd)
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Sides

/// Prominent label telling the athlete which side a one-sided exercise is on.
struct SideBadge: View {
    let side: WorkoutEngine.Side

    var body: some View {
        Label(side.title.uppercased(), systemImage: icon)
            .font(.caption.weight(.heavy))
            .tracking(0.5)
            .foregroundStyle(Color.onEmber)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.ember, in: Capsule())
    }

    private var icon: String {
        switch side {
        case .left: return "arrow.left.circle.fill"
        case .right: return "arrow.right.circle.fill"
        case .both: return "arrow.left.arrow.right.circle.fill"
        }
    }
}

extension View {
    /// Mirrors a demonstration for the right side, so the figure shows the opposite limb working.
    func mirrored(for side: WorkoutEngine.Side?) -> some View {
        scaleEffect(x: side == .right ? -1 : 1, y: 1)
    }
}
