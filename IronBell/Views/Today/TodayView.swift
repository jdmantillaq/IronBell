import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(ProfileStore.self) private var store
    @Query(sort: \WorkoutLog.date, order: .reverse) private var logs: [WorkoutLog]
    @AppStorage("coach.variation") private var variation = 0
    @AppStorage("coach.variationDay") private var variationDay = 0
    @State private var activeWorkout: ResolvedWorkout?

    private var todayKey: Int {
        Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
    }

    private var currentVariation: Int { variationDay == todayKey ? variation : 0 }

    /// Focus of sessions before today, so finishing today's session doesn't change it.
    private var priorFocuses: [String] {
        let start = Calendar.current.startOfDay(for: .now)
        return logs.filter { $0.date < start }.prefix(4).map(\.focus)
    }

    private var trainedToday: Bool {
        logs.contains { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        let session = CoachGenerator.session(for: .now, profile: store.profile,
                                             recentFocuses: priorFocuses, variation: currentVariation)
        let resolved = WorkoutResolver.resolve(session, profile: store.profile)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    WeekProgressView(logs: logs, target: store.profile.trainingDaysPerWeek)
                    sessionCard(session: session, resolved: resolved)
                    quickStarts
                    gearCard
                }
                .padding()
            }
            .background(Color.black)
            .navigationTitle("Coach")
            .fullScreenCover(item: $activeWorkout) { workout in
                WorkoutPlayerView(workout: workout)
            }
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).month().day()).uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.ember)
                .tracking(1)
            Text(trainedToday ? "Nice work today 💪" : "\(greeting). Ready to train?")
                .font(.title2.bold())
        }
    }

    private func sessionCard(session: Workout, resolved: ResolvedWorkout) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("TODAY'S SESSION", systemImage: "bolt.heart.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.onEmber.opacity(0.85))
                Spacer()
                Button {
                    withAnimation(.snappy) { shuffle() }
                } label: {
                    Image(systemName: "shuffle")
                        .font(.subheadline.weight(.bold))
                        .padding(8)
                        .background(Color.onEmber.opacity(0.2), in: Circle())
                }
                .foregroundStyle(Color.onEmber)
                .accessibilityLabel("Generate a different session")
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(session.name)
                    .font(.title.bold())
                    .foregroundStyle(Color.onEmber)
                Text(session.tagline)
                    .font(.subheadline)
                    .foregroundStyle(Color.onEmber.opacity(0.8))
            }

            HStack(spacing: 8) {
                Chip(text: "\(resolved.estimatedMinutes) min", icon: "clock", color: .onEmber)
                Chip(text: session.focus.title, icon: session.focus.icon, color: .onEmber)
                if resolved.isAdapted {
                    Chip(text: "Adapted", icon: "wand.and.stars", color: .onEmber)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(resolved.parts) { part in
                    HStack(alignment: .top, spacing: 10) {
                        Text(part.title.uppercased())
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(Color.onEmber.opacity(0.7))
                            .frame(width: 72, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(part.format.shortName)
                                .font(.subheadline.weight(.semibold))
                            Text(part.items.map(\.exercise.name).joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(Color.onEmber.opacity(0.75))
                                .lineLimit(2)
                        }
                        .foregroundStyle(Color.onEmber)
                    }
                }
            }
            .padding(12)
            .background(.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 12) {
                NavigationLink {
                    WorkoutDetailView(workout: session)
                } label: {
                    Text("Details")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.onEmber.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(Color.onEmber)
                }
                Button {
                    activeWorkout = resolved
                } label: {
                    Label("Start", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.white, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(AppearanceStore.shared.accent.prefersDarkContent ? Color.onEmber : Color.emberDeep)
                }
            }
        }
        .padding(18)
        .background(LinearGradient.emberGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .ember.opacity(0.3), radius: 20, y: 10)
    }

    private var quickStarts: some View {
        let picks = quickPicks
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Quick picks")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(picks) { workout in
                        NavigationLink {
                            WorkoutDetailView(workout: workout)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: workout.primaryKind.icon)
                                    .foregroundStyle(Color.ember)
                                Text(workout.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text(workout.primaryPart?.format.shortName ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(width: 140, alignment: .leading)
                            .padding(14)
                            .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    /// Library workouts that need no substitutions with the athlete's gear, rotated daily.
    private var quickPicks: [Workout] {
        let available = store.profile.available
        let fits = WorkoutLibrary.all.filter { workout in
            workout.parts.allSatisfy { part in
                part.items.allSatisfy { item in
                    ExerciseLibrary.exercise(item.exerciseID)?.requirements.isSubset(of: available) ?? false
                }
            }
        }
        let source = fits.count >= 3 ? fits : WorkoutLibrary.all
        guard !source.isEmpty else { return [] }
        let offset = todayKey % source.count
        return Array((source[offset...] + source[..<offset]).prefix(5))
    }

    private var gearCard: some View {
        NavigationLink {
            EquipmentView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "house.fill")
                    .font(.title3)
                    .foregroundStyle(Color.ember)
                    .frame(width: 44, height: 44)
                    .background(Color.ember.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text("My home gym").font(.headline).foregroundStyle(.primary)
                    Text(store.profile.equipmentSummary).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private func shuffle() {
        if variationDay != todayKey {
            variationDay = todayKey
            variation = 0
        }
        variation += 1
    }
}

struct WeekProgressView: View {
    let logs: [WorkoutLog]
    let target: Int

    private var days: [Date] {
        let calendar = Calendar.current
        guard let start = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    var body: some View {
        let calendar = Calendar.current
        let trainedDays = Set(logs.map { calendar.startOfDay(for: $0.date) })
        let weekDays = days
        let count = weekDays.filter { trainedDays.contains(calendar.startOfDay(for: $0)) }.count

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This week").font(.headline)
                    Text(count >= target ? "Weekly goal reached 🔥" : "\(max(0, target - count)) more session\(target - count == 1 ? "" : "s") to hit your goal")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(count)/\(target)")
                    .font(.title2.bold())
                    .monospacedDigit()
                    .foregroundStyle(count >= target ? Color.ember : .primary)
            }
            HStack {
                ForEach(weekDays, id: \.self) { day in
                    let done = trainedDays.contains(calendar.startOfDay(for: day))
                    let isToday = calendar.isDateInToday(day)
                    VStack(spacing: 6) {
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(isToday ? Color.ember : .secondary)
                        ZStack {
                            Circle()
                                .fill(done ? Color.ember : Color.cardRaised)
                            if done {
                                Image(systemName: "checkmark")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color.onEmber)
                            }
                        }
                        .frame(width: 32, height: 32)
                        .overlay(Circle().stroke(isToday ? Color.ember : .clear, lineWidth: 2))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .card()
    }
}
