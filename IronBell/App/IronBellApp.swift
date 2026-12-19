import SwiftUI
import SwiftData

@main
struct IronBellApp: App {
    @State private var store = ProfileStore()

    init() {
        AirCrashReports.start(
            apiKey: FeedbackConfig.appKey,
            endpoint: FeedbackConfig.crashEndpoint,
            teamID: FeedbackConfig.teamID
        )
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: WorkoutLog.self)
    }
}

struct RootView: View {
    @Environment(ProfileStore.self) private var store
    @Environment(\.modelContext) private var context

    var body: some View {
        Group {
            if store.profile.hasOnboarded {
                MainTabView()
                    // Bring back any workouts saved to Apple Health that the app no longer has,
                    // e.g. after deleting and reinstalling IronBell.
                    .task { await HealthHistory.restore(into: context) }
            } else {
                OnboardingView()
            }
        }
        // Read in a view body so the tint updates as soon as the user picks a new accent.
        .tint(Color.ember)
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Coach", systemImage: "bolt.heart.fill") }
            WorkoutsView()
                .tabItem { Label("Workouts", systemImage: "flame.fill") }
            LibraryView()
                .tabItem { Label("Exercises", systemImage: "books.vertical.fill") }
            ProgressTabView()
                .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
        }
    }
}
