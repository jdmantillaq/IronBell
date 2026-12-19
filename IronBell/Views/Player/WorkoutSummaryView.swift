import SwiftUI
import SwiftData

struct WorkoutSummaryView: View {
    let engine: WorkoutEngine
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(ProfileStore.self) private var store
    @Query(sort: \WorkoutLog.date, order: .reverse) private var logs: [WorkoutLog]
    @State private var feeling: Feeling = .right

    var body: some View {
        let result = engine.result
        let main = result.mainPart
        let previous = logs.filter { $0.workoutID == result.workout.id }
        let isPB = !result.workout.workout.isCoachSession &&
            PersonalBest.isNewBest(main?.scoreValue, isTime: main?.scoreIsTime ?? false, previous: previous)
        let unit = store.profile.unit

        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    Image(systemName: isPB ? "trophy.fill" : "flag.checkered")
                        .font(.system(size: 54))
                        .foregroundStyle(isPB ? .yellow : Color.ember)
                        .padding(.top, 30)
                    Text(isPB ? "New personal best!" : "Workout complete")
                        .font(.largeTitle.bold())
                    Text(result.workout.name)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                if let main {
                    VStack(spacing: 4) {
                        Text(main.title.uppercased() + " · " + main.formatName.uppercased())
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(1)
                        Text(main.scoreText)
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color.ember)
                            .multilineTextAlignment(.center)
                        if let best = PersonalBest.best(in: previous), !isPB {
                            Text("Personal best: \(best.scoreText)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .card(padding: 20)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatTile(value: Fmt.clock(result.duration), label: "Time", icon: "clock.fill")
                    StatTile(value: "\(result.reps)", label: "Reps", icon: "repeat")
                    StatTile(value: Fmt.volume(result.volumeKg, unit: unit), label: "Volume", icon: "scalemass.fill")
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Estimated active energy", systemImage: "flame.fill")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(Fmt.activeEnergy(result.estimatedActiveKcal))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(Color.ember)
                    }
                    if engine.usesDefaultBodyMass {
                        Text("Based on a default weight of \(unit.format(CalorieEstimator.defaultBodyMassKg)).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .card()

                weeklyProgress

                if result.parts.count > 1 {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Breakdown")
                        ForEach(result.parts) { part in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(part.title).font(.headline)
                                    Text(part.formatName).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(part.scoreText)
                                    .font(.subheadline)
                                    .multilineTextAlignment(.trailing)
                                    .foregroundStyle(part.completed ? Color.primary : Color.secondary)
                            }
                        }
                    }
                    .card()
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "How did that feel?")
                    HStack(spacing: 10) {
                        ForEach(Feeling.allCases) { option in
                            Button {
                                feeling = option
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: option.icon).font(.title2)
                                    Text(option.title).font(.caption.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(feeling == option ? Color.ember : Color.cardRaised,
                                            in: RoundedRectangle(cornerRadius: 14))
                                .foregroundStyle(feeling == option ? Color.onEmber : .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("Your coach uses this to adjust the volume of future workouts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .card()

                if result.parts.isEmpty {
                    Button("Close", action: onDone)
                        .buttonStyle(PrimaryButtonStyle())
                } else {
                    Button {
                        save(result)
                    } label: {
                        Label("Save workout", systemImage: "square.and.arrow.down.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    Button("Discard", role: .destructive, action: onDone)
                        .padding(.bottom, 20)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    /// Where this session leaves the athlete against their weekly training goal.
    private var weeklyProgress: some View {
        let calendar = Calendar.current
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now
        let done = logs.filter { $0.date >= weekStart }.count + 1  // includes this session
        let goal = max(1, store.profile.trainingDaysPerWeek)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Training progress", systemImage: "chart.bar.fill")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(min(done, goal)) of \(goal) this week")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color.ember)
            }
            HStack(spacing: 4) {
                ForEach(0..<goal, id: \.self) { index in
                    Capsule()
                        .fill(index < done ? Color.ember : Color.white.opacity(0.12))
                        .frame(height: 6)
                }
            }
            Text(done >= goal ? "Weekly goal reached. Recovery counts too, so rest well." : "\(goal - done) more session\(goal - done == 1 ? "" : "s") to hit your weekly goal.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private func save(_ result: WorkoutResult) {
        let log = WorkoutLog(result: result, feeling: feeling)
        context.insert(log)
        try? context.save()
        // Keep a copy in Apple Health so history survives deleting and reinstalling the app.
        let snapshot = log.snapshot
        Task { await HealthHistory.save(snapshot) }
        let adjusted = store.profile.intensity + feeling.intensityChange
        store.profile.intensity = min(1.5, max(0.6, adjusted))
        onDone()
    }
}
