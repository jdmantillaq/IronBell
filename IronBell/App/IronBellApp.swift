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
    /// A workout that was interrupted when the app closed, waiting for the athlete's decision.
    @State private var pendingSession: SessionSnapshot?
    @State private var resumed: ResumedSession?

    var body: some View {
        tabs
            .task {
                // Offer to pick up a workout the athlete didn't finish.
                pendingSession = SessionStore.load()
            }
            .alert("Resume your workout?", isPresented: Binding(
                get: { pendingSession != nil },
                set: { if !$0 { pendingSession = nil } }
            ), presenting: pendingSession) { session in
                Button("Resume") {
                    if let engine = session.makeEngine() {
                        resumed = ResumedSession(engine: engine)
                    } else {
                        SessionStore.clear()
                    }
                }
                Button("Discard", role: .destructive) { SessionStore.clear() }
            } message: { session in
                Text("You stopped \(session.workout.name) \(session.savedAt.formatted(.relative(presentation: .named))). Pick up where you left off?")
            }
            .fullScreenCover(item: $resumed) { session in
                WorkoutPlayerView(engine: session.engine)
            }
    }

    private var tabs: some View {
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

/// Wraps a restored engine so it can drive `fullScreenCover(item:)`.
private struct ResumedSession: Identifiable {
    let id = UUID()
    let engine: WorkoutEngine
}
