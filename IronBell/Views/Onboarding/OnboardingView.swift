import PostHog
import SwiftUI

struct OnboardingView: View {
    @Environment(ProfileStore.self) private var store
    @State private var step = 0
    private let lastStep = 4

    var body: some View {
        VStack(spacing: 0) {
            if step > 0 {
                ProgressView(value: Double(step), total: Double(lastStep))
                    .tint(Color.ember)
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            Group {
                switch step {
                case 0: welcome.postHogScreenView("Onboarding Welcome")
                case 1: goalStep.postHogScreenView("Onboarding Goal")
                case 2: levelStep.postHogScreenView("Onboarding Level")
                case 3: equipmentStep.postHogScreenView("Onboarding Equipment")
                default: scheduleStep.postHogScreenView("Onboarding Schedule")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))

            HStack(spacing: 12) {
                if step > 0 {
                    Button("Back") {
                        withAnimation { step -= 1 }
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                }
                Button(step == 0 ? "Get started" : (step == lastStep ? "Start training" : "Continue")) {
                    next()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding()
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func next() {
        if step == lastStep {
            store.profile.hasOnboarded = true
        } else {
            withAnimation { step += 1 }
        }
    }

    // MARK: Steps

    private var welcome: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle()
                    .fill(LinearGradient.emberGradient)
                    .frame(width: 140, height: 140)
                    .shadow(color: .ember.opacity(0.5), radius: 30)
                Image(systemName: "figure.strengthtraining.functional")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(.white)
            }
            VStack(spacing: 10) {
                Text("IronBell")
                    .font(.system(size: 44, weight: .black, design: .rounded))
                Text("Kettlebell training with a coach that adapts to you, your goals and the gear you have at home.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            VStack(alignment: .leading, spacing: 14) {
                featureRow("bolt.heart.fill", "Daily coach sessions, built for you")
                featureRow("stopwatch.fill", "AMRAP, EMOM, For Time and Tabata timers")
                featureRow("house.fill", "Uses only the equipment you have")
                featureRow("chart.line.uptrend.xyaxis", "Track PRs, streaks and volume")
            }
            .padding(.top, 8)
            Spacer()
        }
        .padding()
    }

    private func featureRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .foregroundStyle(Color.ember)
                .frame(width: 28)
            Text(text).font(.subheadline)
        }
    }

    private var goalStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                stepTitle("What's your goal?", "Your coach uses this to plan your sessions.")
                ForEach(TrainingGoal.allCases) { goal in
                    OptionRow(icon: goal.icon, title: goal.title, subtitle: goal.subtitle,
                              selected: store.profile.goal == goal) {
                        store.profile.goal = goal
                    }
                }
            }
            .padding()
        }
    }

    private var levelStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                stepTitle("Your experience", "This sets your starting volume. Feedback after each workout fine-tunes it.")
                ForEach(FitnessLevel.allCases) { level in
                    OptionRow(icon: level == .beginner ? "1.circle.fill" : (level == .intermediate ? "2.circle.fill" : "3.circle.fill"),
                              title: level.title, subtitle: level.subtitle,
                              selected: store.profile.level == level) {
                        store.profile.level = level
                    }
                }
            }
            .padding()
        }
    }

    private var equipmentStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepTitle("Your home gym", "Add your kettlebells and anything else you have. Workouts adapt automatically.")
                .padding(.horizontal)
            EquipmentForm()
        }
    }

    private var scheduleStep: some View {
        @Bindable var store = store
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                stepTitle("Your schedule", "How often and how long do you want to train?")

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Training days per week")
                    HStack {
                        ForEach(2...6, id: \.self) { n in
                            Button {
                                store.profile.trainingDaysPerWeek = n
                            } label: {
                                Text("\(n)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(store.profile.trainingDaysPerWeek == n ? Color.ember : Color.cardRaised,
                                                in: RoundedRectangle(cornerRadius: 12))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Session length")
                    Picker("Session length", selection: $store.profile.sessionMinutes) {
                        ForEach([20, 30, 45, 60], id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Weight units")
                    Picker("Units", selection: $store.profile.unit) {
                        Text("Kilograms").tag(WeightUnit.kg)
                        Text("Pounds").tag(WeightUnit.lb)
                    }
                    .pickerStyle(.segmented)
                }
                .card()
            }
            .padding()
        }
    }

    private func stepTitle(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.largeTitle.bold())
            Text(subtitle).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }
}

struct OptionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(selected ? .white : Color.ember)
                    .frame(width: 48, height: 48)
                    .background(selected ? Color.ember : Color.ember.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.ember : .secondary)
            }
            .padding(14)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(selected ? Color.ember : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}
