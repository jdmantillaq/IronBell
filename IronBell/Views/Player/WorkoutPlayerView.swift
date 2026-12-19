import SwiftUI

/// Workout mode: a full-screen, step-by-step flow from overview through warm-up, training,
/// cool-down and results, without needing to leave the player.
struct WorkoutPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(ProfileStore.self) private var store
    @State private var engine: WorkoutEngine
    @State private var confirmEnd = false
    @State private var showOverview: Bool
    /// The exercise whose how-to guide is open, if any.
    @State private var guideExercise: Exercise?
    @State private var resumeAfterGuide = false

    init(workout: ResolvedWorkout) {
        _engine = State(initialValue: WorkoutEngine(workout: workout))
        _showOverview = State(initialValue: true)
    }

    /// Resumes a session that was saved when the app closed.
    init(engine: WorkoutEngine) {
        _engine = State(initialValue: engine)
        _showOverview = State(initialValue: false)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if showOverview {
                WorkoutOverviewView(workout: engine.workout, unit: store.profile.unit, results: [], onClose: {
                    engine.stop()
                    dismiss()
                }) {
                    Button {
                        showOverview = false
                        engine.begin()
                    } label: {
                        Label("Start workout", systemImage: "play.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .transition(.opacity)
            } else {
                switch engine.phase {
                case .finished:
                    WorkoutSummaryView(engine: engine) { close() }
                case .partComplete:
                    PartCompleteView(engine: engine, unit: store.profile.unit) { confirmEnd = true }
                default:
                    activeView
                }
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
        .animation(.easeInOut(duration: 0.25), value: showOverview)
        // Save progress at every step so the session can be resumed if the app is closed.
        .onChange(of: engine.checkpoint) { SessionStore.save(engine) }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { SessionStore.save(engine) }
        }
        .sheet(item: $guideExercise, onDismiss: {
            if resumeAfterGuide { engine.resume() }
            resumeAfterGuide = false
        }) { exercise in
            NavigationStack {
                ExerciseDetailView(exercise: exercise)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Back to workout") { guideExercise = nil }
                        }
                    }
            }
            .preferredColorScheme(.dark)
        }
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
                close()
            }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("You can save the work you've done so far, or discard it.")
        }
        .statusBarHidden(engine.phase == .running)
    }

    /// Leaves workout mode for good: the session no longer needs to be resumable.
    private func close() {
        SessionStore.clear()
        engine.stop()
        dismiss()
    }

    /// Opens the how-to guide, pausing the clock while the athlete reads it.
    private func showGuide(for exercise: Exercise) {
        resumeAfterGuide = engine.phase == .running
        if resumeAfterGuide { engine.pause() }
        guideExercise = exercise
    }

    // MARK: - Active

    private var activeView: some View {
        VStack(spacing: 0) {
            topBar
            WorkoutProgressBar(parts: engine.partProgress, current: engine.partIndex)
                .padding(.top, 10)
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

            // Exercise counter across the whole workout, e.g. "03 / 12".
            VStack(spacing: 0) {
                Text(String(format: "%02d", engine.exerciseNumber))
                    .font(.subheadline.weight(.heavy))
                Text("/ \(String(format: "%02d", engine.totalExercises))")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .monospacedDigit()
            .frame(width: 40, height: 40)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Exercise \(engine.exerciseNumber) of \(engine.totalExercises)")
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
                        Button {
                            showGuide(for: next.exercise)
                        } label: {
                            Label("How to do it", systemImage: "info.circle")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.rest)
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
                        Button {
                            showGuide(for: item.exercise)
                        } label: {
                            Image(systemName: "info.circle")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("How to do \(item.exercise.name)")
                    }
                    if engine.isCoolDown {
                        BreathingGuide(isActive: engine.phase == .running)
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

/// After each block, return to the workout plan: finished blocks are ticked off with their
/// results, the next block is highlighted, and the athlete starts it when ready.
struct PartCompleteView: View {
    let engine: WorkoutEngine
    let unit: WeightUnit
    let onEnd: () -> Void

    private var nextIsCoolDown: Bool {
        engine.nextPart.map { RoutineStage(rawValue: $0.title) == .coolDown } ?? false
    }

    var body: some View {
        WorkoutOverviewView(workout: engine.workout, unit: unit, results: engine.results, onClose: onEnd) {
            VStack(spacing: 12) {
                Button {
                    engine.startNextPart()
                } label: {
                    Label("Start \(engine.nextPart?.title ?? "next part")", systemImage: "play.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                if nextIsCoolDown {
                    Button("Skip cool-down and finish") { engine.endWorkout() }
                        .foregroundStyle(.secondary)
                } else {
                    Button("End workout", action: onEnd)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Progress

/// One segment per workout block (warm-up, main parts, cool-down), filled as each is completed.
struct WorkoutProgressBar: View {
    let parts: [Double]
    let current: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(parts.enumerated()), id: \.offset) { index, value in
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(index == current ? Color.ember : Color.ember.opacity(0.6))
                            .frame(width: proxy.size.width * min(1, max(0, value)))
                    }
                }
                .frame(height: 4)
            }
        }
        .animation(.linear(duration: 0.2), value: parts)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Block \(current + 1) of \(parts.count)")
    }
}

// MARK: - Cool-down

/// A slow pulsing circle that paces breathing during stretches: 4 s in, 4 s out.
struct BreathingGuide: View {
    let isActive: Bool
    private let cycle: TimeInterval = 8

    var body: some View {
        TimelineView(.animation(paused: !isActive)) { context in
            let t = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
            let inhaling = t < cycle / 2
            // Smooth 0...1...0 over one cycle.
            let amount = (1 - cos(t / cycle * 2 * .pi)) / 2
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.rest.opacity(0.15))
                    Circle()
                        .fill(Color.rest.opacity(0.5))
                        .scaleEffect(0.4 + 0.6 * amount)
                }
                .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isActive ? (inhaling ? "Breathe in…" : "Breathe out…") : "Breathe slowly")
                        .font(.headline)
                        .foregroundStyle(Color.rest)
                    Text("Relax into the stretch. No bouncing.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Breathe slowly: four seconds in, four seconds out")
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
