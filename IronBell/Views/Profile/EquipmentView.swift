import SwiftUI

struct EquipmentView: View {
    var body: some View {
        EquipmentForm()
            .navigationTitle("My Equipment")
    }
}

/// Editable list of the athlete's kettlebells and other home equipment.
struct EquipmentForm: View {
    @Environment(ProfileStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let unit = store.profile.unit

        Form {
            Section {
                if store.profile.kettlebells.isEmpty {
                    Text("No kettlebells yet. Add the ones you own below.")
                        .foregroundStyle(.secondary)
                }
                ForEach($store.profile.kettlebells) { $bell in
                    HStack {
                        Image(systemName: "scalemass.fill")
                            .foregroundStyle(Color.ember)
                        Text(unit.format(bell.weightKg))
                            .font(.headline)
                            .monospacedDigit()
                        Spacer()
                        Stepper(value: $bell.count, in: 1...4) {
                            Text("× \(bell.count)")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .fixedSize()
                    }
                }
                .onDelete { offsets in
                    store.profile.kettlebells.remove(atOffsets: offsets)
                }

                Menu {
                    ForEach(unit.presetsKg, id: \.self) { kg in
                        Button(unit.format(kg)) { addBell(kg) }
                    }
                } label: {
                    Label("Add kettlebell", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Kettlebells")
            } footer: {
                Text("Have two bells of the same weight? Set the count to 2 to unlock double-kettlebell movements. Swipe to remove one.")
            }

            Section {
                ForEach(Gear.allCases) { gear in
                    Toggle(isOn: binding(for: gear)) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(gear.name)
                                Text(gear.detail).font(.caption).foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: gear.icon).foregroundStyle(Color.ember)
                        }
                    }
                }
            } header: {
                Text("Other equipment")
            }

            Section {
                let total = ExerciseLibrary.all.count
                let unlocked = ExerciseLibrary.all.filter { store.profile.canDo($0) }.count
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(unlocked) of \(total) exercises unlocked")
                            .font(.headline)
                        Spacer()
                        Text("\(Int(Double(unlocked) / Double(max(total, 1)) * 100))%")
                            .foregroundStyle(Color.ember)
                            .bold()
                    }
                    ProgressView(value: Double(unlocked), total: Double(max(total, 1)))
                        .tint(Color.ember)
                }
                .padding(.vertical, 4)
            } footer: {
                Text("Workouts that call for equipment you don't have are adapted with the best alternative.")
            }
        }
    }

    private func binding(for gear: Gear) -> Binding<Bool> {
        Binding(
            get: { store.profile.gear.contains(gear) },
            set: { isOn in
                if isOn { store.profile.gear.insert(gear) } else { store.profile.gear.remove(gear) }
            }
        )
    }

    private func addBell(_ kg: Double) {
        if let index = store.profile.kettlebells.firstIndex(where: { abs($0.weightKg - kg) < 0.01 }) {
            store.profile.kettlebells[index].count = min(4, store.profile.kettlebells[index].count + 1)
        } else {
            store.profile.kettlebells.append(KettlebellEntry(weightKg: kg))
            store.profile.kettlebells.sort { $0.weightKg < $1.weightKg }
        }
    }
}
