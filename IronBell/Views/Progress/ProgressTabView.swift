import SwiftUI
import SwiftData
import Charts

struct ProgressTabView: View {
    @Environment(ProfileStore.self) private var store
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutLog.date, order: .reverse) private var logs: [WorkoutLog]
    @State private var metric: ChartMetric = .minutes

    enum ChartMetric: String, CaseIterable, Identifiable {
        case minutes = "Minutes"
        case sessions = "Sessions"
        case reps = "Reps"
        var id: String { rawValue }
    }

    struct WeekBucket: Identifiable {
        let start: Date
        let minutes: Double
        let sessions: Int
        let reps: Int
        var id: Date { start }
    }

    var body: some View {
        NavigationStack {
            Group {
                if logs.isEmpty {
                    ContentUnavailableView {
                        Label("No workouts yet", systemImage: "chart.bar.xaxis")
                    } description: {
                        Text("Finish your first session and your progress, streaks and personal bests will show up here.")
                    }
                } else {
                    content
                }
            }
            .navigationTitle("Progress")
        }
    }

    private var content: some View {
        let unit = store.profile.unit
        let totalMinutes = logs.reduce(0) { $0 + $1.durationSeconds } / 60
        let totalReps = logs.reduce(0) { $0 + $1.totalReps }
        let totalVolume = logs.reduce(0) { $0 + $1.volumeKg }

        return List {
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatTile(value: "\(streak)", label: "Day streak", icon: "flame.fill")
                    StatTile(value: "\(logs.count)", label: "Workouts", icon: "checkmark.seal.fill")
                    StatTile(value: "\(Int(totalMinutes))", label: "Minutes trained", icon: "clock.fill")
                    StatTile(value: Fmt.volume(totalVolume, unit: unit), label: "Total volume", icon: "scalemass.fill")
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                Text("\(totalReps) total reps · \(weeksActive) active week\(weeksActive == 1 ? "" : "s")")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }

            Section {
                Picker("Metric", selection: $metric) {
                    ForEach(ChartMetric.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                // Read the accent here, in the view body, so the chart redraws when it changes;
                // Chart builds its marks outside of SwiftUI's observation tracking.
                let barColor = Color.ember
                Chart(weeklyBuckets) { bucket in
                    BarMark(
                        x: .value("Week", bucket.start, unit: .weekOfYear),
                        y: .value(metric.rawValue, value(for: bucket))
                    )
                    .foregroundStyle(barColor.gradient)
                    .cornerRadius(4)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
                .frame(height: 180)
                .padding(.vertical, 8)
            } header: {
                Text("Last 8 weeks")
            }

            let bests = personalBests
            if !bests.isEmpty {
                Section("Personal bests") {
                    ForEach(bests) { log in
                        HStack {
                            Image(systemName: "trophy.fill").foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(log.workoutName).font(.headline)
                                Text(log.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(log.scoreText)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.ember)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
            }

            Section("History") {
                ForEach(logs) { log in
                    NavigationLink {
                        LogDetailView(log: log)
                    } label: {
                        HistoryRow(log: log)
                    }
                }
                .onDelete { offsets in
                    for index in offsets {
                        let id = logs[index].id
                        context.delete(logs[index])
                        // Also remove the Apple Health copy so it isn't restored later.
                        Task { await HealthHistory.delete(id: id) }
                    }
                    try? context.save()
                }
            }
        }
    }

    private func value(for bucket: WeekBucket) -> Double {
        switch metric {
        case .minutes: return bucket.minutes
        case .sessions: return Double(bucket.sessions)
        case .reps: return Double(bucket.reps)
        }
    }

    private var weeklyBuckets: [WeekBucket] {
        let calendar = Calendar.current
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else { return [] }
        return (0..<8).reversed().compactMap { offset -> WeekBucket? in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: thisWeek),
                  let end = calendar.date(byAdding: .day, value: 7, to: start) else { return nil }
            let inWeek = logs.filter { $0.date >= start && $0.date < end }
            return WeekBucket(
                start: start,
                minutes: inWeek.reduce(0) { $0 + $1.durationSeconds } / 60,
                sessions: inWeek.count,
                reps: inWeek.reduce(0) { $0 + $1.totalReps }
            )
        }
    }

    /// Consecutive days with a workout, ending today or yesterday.
    private var streak: Int {
        let calendar = Calendar.current
        let days = Set(logs.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: .now)
        if !days.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day), days.contains(yesterday) else { return 0 }
            day = yesterday
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    private var weeksActive: Int {
        let calendar = Calendar.current
        return Set(logs.compactMap { calendar.dateInterval(of: .weekOfYear, for: $0.date)?.start }).count
    }

    private var personalBests: [WorkoutLog] {
        let grouped = Dictionary(grouping: logs.filter { !$0.isCoachSession && $0.scoreValue != nil }, by: \.workoutID)
        return grouped.values.compactMap { PersonalBest.best(in: $0) }.sorted { $0.workoutName < $1.workoutName }
    }
}

struct HistoryRow: View {
    let log: WorkoutLog

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(log.date.formatted(.dateTime.day()))
                    .font(.headline)
                Text(log.date.formatted(.dateTime.month(.abbreviated)).uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.ember)
            }
            .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(log.workoutName)
                    .font(.headline)
                    .lineLimit(1)
                Text("\(Fmt.minutes(log.durationSeconds)) · \(log.scoreText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: log.feeling.icon)
                .foregroundStyle(.secondary)
        }
    }
}

struct LogDetailView: View {
    let log: WorkoutLog
    @Environment(ProfileStore.self) private var store

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(log.workoutName).font(.title2.bold())
                    Text(log.date.formatted(date: .complete, time: .shortened))
                        .foregroundStyle(.secondary)
                    Text(log.scoreText)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Color.ember)
                        .padding(.top, 4)
                }
                .padding(.vertical, 6)
            }

            Section("Stats") {
                LabeledContent("Duration", value: Fmt.clock(log.durationSeconds))
                if let kcal = log.estimatedActiveKcal {
                    LabeledContent("Estimated active energy", value: Fmt.activeEnergy(kcal))
                }
                LabeledContent("Reps", value: "\(log.totalReps)")
                LabeledContent("Volume", value: Fmt.volume(log.volumeKg, unit: store.profile.unit))
                LabeledContent("Felt", value: log.feeling.title)
            }

            if !log.partLines.isEmpty {
                Section("Parts") {
                    ForEach(log.partLines, id: \.self) { line in
                        Text(line).font(.subheadline)
                    }
                }
            }

            let exercises = log.exerciseIDs.compactMap(ExerciseLibrary.exercise)
            if !exercises.isEmpty {
                Section("Exercises") {
                    ForEach(exercises) { exercise in
                        NavigationLink {
                            ExerciseDetailView(exercise: exercise)
                        } label: {
                            Label(exercise.name, systemImage: exercise.icon)
                        }
                    }
                }
            }
        }
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
    }
}
