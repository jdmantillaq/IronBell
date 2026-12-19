import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    let workout: Workout

    @Environment(ProfileStore.self) private var store
    @Query(sort: \WorkoutLog.date, order: .reverse) private var logs: [WorkoutLog]
    @State private var activeWorkout: ResolvedWorkout?

    var body: some View {
        let resolved = WorkoutResolver.resolve(workout, profile: store.profile)
        let history = logs.filter { $0.workoutID == workout.id }

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(workout.name)
                        .font(.largeTitle.bold())
                    Text(workout.details)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Chip(text: "\(resolved.estimatedMinutes) min", icon: "clock", color: .ember)
                        Chip(text: workout.focus.title, icon: workout.focus.icon)
                        HStack(spacing: 4) {
                            DifficultyBars(level: workout.difficulty)
                            Text(["Easy", "Moderate", "Hard"][max(0, min(2, workout.difficulty - 1))])
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.leading, 4)
                    }
                }

                if !resolved.requirements.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(Array(resolved.requirements).sorted { $0.rawValue < $1.rawValue }, id: \.self) { req in
                            Label(req.name, systemImage: req.icon)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if resolved.isAdapted {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Adapted to your equipment and level", systemImage: "wand.and.stars")
                            .font(.headline)
                            .foregroundStyle(.mint)
                        ForEach(resolved.substitutions) { item in
                            if let original = item.original {
                                HStack(spacing: 6) {
                                    Text(original.name).strikethrough().foregroundStyle(.secondary)
                                    Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary)
                                    Text(item.exercise.name)
                                }
                                .font(.subheadline)
                            }
                        }
                    }
                    .card()
                }

                if let best = PersonalBest.best(in: history) {
                    HStack {
                        Image(systemName: "trophy.fill").foregroundStyle(.yellow)
                        VStack(alignment: .leading) {
                            Text("Personal best").font(.caption).foregroundStyle(.secondary)
                            Text(best.scoreText).font(.headline)
                        }
                        Spacer()
                        Text("\(history.count)× done")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .card()
                }

                ForEach(resolved.parts) { part in
                    PartCard(part: part, unit: store.profile.unit)
                }
            }
            .padding()
            .padding(.bottom, 80)
        }
        .background(Color.black)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button {
                activeWorkout = resolved
            } label: {
                Label("Start workout", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal)
            .padding(.bottom, 8)
            .background(
                LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            )
        }
        .fullScreenCover(item: $activeWorkout) { workout in
            WorkoutPlayerView(workout: workout)
        }
    }
}

struct PartCard: View {
    let part: ResolvedPart
    let unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(part.title)
                    .font(.title3.bold())
                Spacer()
                Chip(text: part.format.shortName, icon: part.format.kind.icon, color: .ember)
            }
            Text(part.format.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                ForEach(part.items) { item in
                    NavigationLink {
                        ExerciseDetailView(exercise: item.exercise)
                    } label: {
                        HStack(spacing: 12) {
                            ExerciseIcon(exercise: item.exercise, size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.exercise.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                if let w = item.weightKg {
                                    Text(item.exercise.usesPair ? "2 × \(unit.format(w))" : unit.format(w))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if part.showsTargets {
                                Text(item.targetLabel)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.ember)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if item.id != part.items.last?.id {
                        Divider().padding(.leading, 52)
                    }
                }
            }
        }
        .card()
    }
}
