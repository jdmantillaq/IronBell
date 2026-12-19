import SwiftUI

struct WorkoutsView: View {
    @Environment(ProfileStore.self) private var store
    @State private var search = ""
    @State private var kind: FormatKind?
    @State private var exactOnly = false

    private var filtered: [Workout] {
        let available = store.profile.available
        return WorkoutLibrary.all.filter { workout in
            if let kind, !workout.parts.contains(where: { $0.format.kind == kind }) { return false }
            if exactOnly {
                let fits = workout.parts.allSatisfy { part in
                    part.items.allSatisfy { ExerciseLibrary.exercise($0.exerciseID)?.requirements.isSubset(of: available) ?? false }
                }
                if !fits { return false }
            }
            if !search.isEmpty {
                let haystack = ([workout.name, workout.tagline] + workout.parts.flatMap { $0.items.compactMap { ExerciseLibrary.exercise($0.exerciseID)?.name } })
                    .joined(separator: " ")
                if !haystack.localizedCaseInsensitiveContains(search) { return false }
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterPill(title: "All", icon: "square.grid.2x2.fill", selected: kind == nil) { kind = nil }
                            ForEach(FormatKind.allCases) { option in
                                FilterPill(title: option.rawValue, icon: option.icon, selected: kind == option) {
                                    kind = kind == option ? nil : option
                                }
                            }
                        }
                    }

                    ForEach(filtered) { workout in
                        NavigationLink {
                            WorkoutDetailView(workout: workout)
                        } label: {
                            WorkoutCard(resolved: WorkoutResolver.resolve(workout, profile: store.profile))
                        }
                        .buttonStyle(.plain)
                    }

                    if filtered.isEmpty {
                        ContentUnavailableView("No workouts match", systemImage: "line.3.horizontal.decrease.circle",
                                               description: Text("Try a different filter or add more equipment."))
                            .padding(.top, 40)
                    }
                }
                .padding()
            }
            .background(Color.black)
            .navigationTitle("Workouts")
            .searchable(text: $search, prompt: "Search workouts or exercises")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Toggle("Only exact equipment matches", isOn: $exactOnly)
                    } label: {
                        Image(systemName: exactOnly ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                }
            }
        }
    }
}

struct FilterPill: View {
    let title: String
    let icon: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(selected ? Color.ember : Color.card, in: Capsule())
                .foregroundStyle(selected ? Color.onEmber : Color.primary)
        }
        .buttonStyle(.plain)
    }
}

struct WorkoutCard: View {
    let resolved: ResolvedWorkout

    var body: some View {
        let workout = resolved.workout
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: workout.primaryKind.icon)
                    .font(.title3)
                    .foregroundStyle(Color.ember)
                    .frame(width: 44, height: 44)
                    .background(Color.ember.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    Text(workout.name)
                        .font(.headline)
                    Text(workout.tagline)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
                DifficultyBars(level: workout.difficulty)
            }
            HStack(spacing: 6) {
                Chip(text: workout.primaryPart?.format.shortName ?? "", color: .ember)
                Chip(text: "\(resolved.estimatedMinutes) min", icon: "clock")
                Chip(text: workout.focus.title)
                if resolved.isAdapted {
                    Chip(text: "Adapted", icon: "wand.and.stars", color: .mint)
                }
            }
        }
        .card()
    }
}
