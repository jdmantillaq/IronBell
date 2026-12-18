import SwiftUI

struct LibraryView: View {
    @Environment(ProfileStore.self) private var store
    @State private var search = ""
    @State private var category: ExerciseCategory?
    @State private var onlyAvailable = false

    private var filtered: [Exercise] {
        ExerciseLibrary.all
            .filter { category == nil || $0.category == category }
            .filter { !onlyAvailable || store.profile.canDo($0) }
            .filter { exercise in
                search.isEmpty
                    || exercise.name.localizedCaseInsensitiveContains(search)
                    || exercise.muscles.contains { $0.name.localizedCaseInsensitiveContains(search) }
            }
            .sorted { lhs, rhs in
                if lhs.category != rhs.category {
                    let order = ExerciseCategory.allCases
                    return (order.firstIndex(of: lhs.category) ?? 0) < (order.firstIndex(of: rhs.category) ?? 0)
                }
                return lhs.name < rhs.name
            }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterPill(title: "All", icon: "square.grid.2x2.fill", selected: category == nil) { category = nil }
                            ForEach(ExerciseCategory.allCases) { option in
                                FilterPill(title: option.name, icon: option.icon, selected: category == option) {
                                    category = category == option ? nil : option
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section {
                    ForEach(filtered) { exercise in
                        NavigationLink {
                            ExerciseDetailView(exercise: exercise)
                        } label: {
                            ExerciseRow(exercise: exercise, available: store.profile.canDo(exercise))
                        }
                    }
                } header: {
                    Text("\(filtered.count) exercises")
                }
            }
            .navigationTitle("Exercises")
            .searchable(text: $search, prompt: "Search exercises or muscles")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onlyAvailable.toggle()
                    } label: {
                        Label("My equipment", systemImage: onlyAvailable ? "house.fill" : "house")
                    }
                    .accessibilityLabel(onlyAvailable ? "Show all exercises" : "Show only exercises I can do")
                }
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    let available: Bool

    var body: some View {
        HStack(spacing: 12) {
            ExerciseIcon(exercise: exercise)
                .opacity(available ? 1 : 0.4)
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(available ? Color.primary : Color.secondary)
                Text(exercise.muscles.prefix(3).map(\.name).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !available {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Needs equipment you don't have")
            }
            DifficultyBars(level: exercise.difficulty)
        }
        .padding(.vertical, 2)
    }
}
