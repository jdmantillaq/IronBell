import SwiftUI

struct ProfileView: View {
    @Environment(ProfileStore.self) private var store
    @State private var showFeedback = false
    @State private var confirmRestart = false

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            Form {
                Section("Training") {
                    Picker("Goal", selection: $store.profile.goal) {
                        ForEach(TrainingGoal.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Level", selection: $store.profile.level) {
                        ForEach(FitnessLevel.allCases) { Text($0.title).tag($0) }
                    }
                    Stepper(value: $store.profile.trainingDaysPerWeek, in: 2...7) {
                        LabeledContent("Days per week", value: "\(store.profile.trainingDaysPerWeek)")
                    }
                    Picker("Session length", selection: $store.profile.sessionMinutes) {
                        ForEach([20, 30, 45, 60], id: \.self) { Text("\($0) min").tag($0) }
                    }
                }

                Section("Equipment") {
                    NavigationLink {
                        EquipmentView()
                    } label: {
                        LabeledContent {
                            Text(store.profile.equipmentSummary)
                        } label: {
                            Label("My home gym", systemImage: "house.fill")
                        }
                    }
                }

                Section {
                    LabeledContent("Coach intensity") {
                        Text("\(Int((store.profile.intensity * 100).rounded()))%")
                            .monospacedDigit()
                            .foregroundStyle(intensityColor)
                    }
                    Slider(value: $store.profile.intensity, in: 0.6...1.5, step: 0.05) {
                        Text("Intensity")
                    } minimumValueLabel: {
                        Image(systemName: "tortoise.fill")
                    } maximumValueLabel: {
                        Image(systemName: "hare.fill")
                    }
                    if abs(store.profile.intensity - 1) > 0.001 {
                        Button("Reset to 100%") { store.profile.intensity = 1 }
                    }
                } header: {
                    Text("Adaptive coaching")
                } footer: {
                    Text("Rating a workout \"too easy\" or \"too hard\" nudges this up or down by 5%. It scales the reps and work time in every workout.")
                }

                Section("Workout player") {
                    Picker("Weight units", selection: $store.profile.unit) {
                        Text("kg").tag(WeightUnit.kg)
                        Text("lb").tag(WeightUnit.lb)
                    }
                    Toggle("Voice coaching", isOn: $store.profile.voiceCues)
                    Toggle("Haptics", isOn: $store.profile.haptics)
                }

                Section {
                    Button("Send Feedback") { showFeedback = true }
                    Button("Redo setup") { confirmRestart = true }
                } footer: {
                    Text("IronBell \(appVersion). Train smart: warm up, learn each movement with a light bell, and stop if anything hurts.")
                }
            }
            .navigationTitle("Profile")
            .sheet(isPresented: $showFeedback) { FeedbackView() }
            .confirmationDialog("Go through setup again?", isPresented: $confirmRestart, titleVisibility: .visible) {
                Button("Redo setup") { store.profile.hasOnboarded = false }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your workout history is kept.")
            }
        }
    }

    private var intensityColor: Color {
        let value = store.profile.intensity
        if value > 1.05 { return .ember }
        if value < 0.95 { return .mint }
        return .primary
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}
