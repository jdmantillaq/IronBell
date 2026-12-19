import PostHog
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
        let config = PostHogConfig(projectToken: "ak_production_u_mErMfT_6TyZmK71xZiahK7gDqOATXTal243WB1eec", host: "https://apps.air.build/traffic")
        config.captureApplicationLifecycleEvents = true
        config.captureScreenViews = false
        config.capturePushNotificationSubscriptions = false
        config.capturePushNotificationOpened = false
        config.sessionReplay = false
        config.surveys = false
        config.preloadFeatureFlags = false
        config.sendFeatureFlagEvent = false
        config.personProfiles = .never
        config.setDefaultPersonProperties = false
        config.disableGeoIp = true
        PostHogSDK.shared.setup(config)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Color.ember)
        }
        .modelContainer(for: WorkoutLog.self)
    }
}

struct RootView: View {
    @Environment(ProfileStore.self) private var store
    @Environment(\.modelContext) private var context

    var body: some View {
        if store.profile.hasOnboarded {
            MainTabView()
                // Bring back any workouts saved to Apple Health that the app no longer has,
                // e.g. after deleting and reinstalling IronBell.
                .task { await HealthHistory.restore(into: context) }
        } else {
            OnboardingView()
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .postHogScreenView("Coach")
                .tabItem { Label("Coach", systemImage: "bolt.heart.fill") }
            WorkoutsView()
                .postHogScreenView("Workouts")
                .tabItem { Label("Workouts", systemImage: "flame.fill") }
            LibraryView()
                .postHogScreenView("Exercises")
                .tabItem { Label("Exercises", systemImage: "books.vertical.fill") }
            ProgressTabView()
                .postHogScreenView("Progress")
                .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
            ProfileView()
                .postHogScreenView("Profile")
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
        }
    }
}
