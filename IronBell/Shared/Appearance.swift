import SwiftUI
import Observation
import UIKit

/// A user-selectable accent color. Each theme is the default ember orange rotated around the
/// color wheel, and has a matching alternate app icon generated the same way.
enum AccentTheme: String, CaseIterable, Identifiable, Codable {
    case ember
    case crimson
    case gold
    case lime
    case teal
    case blue
    case violet
    case pink

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ember: return "Ember"
        case .crimson: return "Crimson"
        case .gold: return "Gold"
        case .lime: return "Lime"
        case .teal: return "Teal"
        case .blue: return "Blue"
        case .violet: return "Violet"
        case .pink: return "Pink"
        }
    }

    /// Degrees of hue rotation from ember. Keep in sync with the script that generated the
    /// `AppIcon-*` asset sets, so the in-app color matches the home screen icon.
    private var hueOffset: Double {
        switch self {
        case .ember: return 0
        case .crimson: return -27
        case .gold: return 23
        case .lime: return 119
        case .teal: return 157
        case .blue: return 191
        case .violet: return 247
        case .pink: return 305
        }
    }

    /// Ember's original colors expressed in HSB, so every theme keeps the same saturation and brightness.
    private static let primaryHue = 21.2, primarySaturation = 0.85, primaryBrightness = 1.0
    private static let deepHue = 9.6, deepSaturation = 0.88, deepBrightness = 0.85

    var primary: Color {
        Color(hue: Self.wrap(Self.primaryHue + hueOffset), saturation: Self.primarySaturation, brightness: Self.primaryBrightness)
    }

    var deep: Color {
        Color(hue: Self.wrap(Self.deepHue + hueOffset), saturation: Self.deepSaturation, brightness: Self.deepBrightness)
    }

    /// Color for rest periods in the workout player. Normally mint, but when the accent's hue is
    /// close to mint (Lime, Teal) it switches to purple so work and rest never look alike.
    var restColor: Color {
        let mintHue = 175.0
        let hue = Self.wrap(Self.primaryHue + hueOffset) * 360
        let distance = min(abs(hue - mintHue), 360 - abs(hue - mintHue))
        return distance < 60 ? .purple : .mint
    }

    /// True for bright accents (Gold, Lime, Teal) where white text would be hard to read,
    /// so text and icons drawn on top of the accent should be dark instead.
    var prefersDarkContent: Bool {
        Self.luminance(hue: Self.primaryHue + hueOffset, saturation: Self.primarySaturation, brightness: Self.primaryBrightness) > 0.45
    }

    /// Text and icon color to use on top of an accent-colored background.
    var foreground: Color {
        prefersDarkContent ? Color(white: 0.08) : .white
    }

    /// WCAG relative luminance (0 = black, 1 = white) of an HSB color given in degrees.
    private static func luminance(hue: Double, saturation: Double, brightness: Double) -> Double {
        let h = wrap(hue) * 6
        let c = brightness * saturation
        let x = c * (1 - abs(h.truncatingRemainder(dividingBy: 2) - 1))
        let m = brightness - c
        let (r, g, b): (Double, Double, Double)
        switch h {
        case ..<1: (r, g, b) = (c, x, 0)
        case ..<2: (r, g, b) = (x, c, 0)
        case ..<3: (r, g, b) = (0, c, x)
        case ..<4: (r, g, b) = (0, x, c)
        case ..<5: (r, g, b) = (x, 0, c)
        default: (r, g, b) = (c, 0, x)
        }
        func linear(_ v: Double) -> Double {
            v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(r + m) + 0.7152 * linear(g + m) + 0.0722 * linear(b + m)
    }

    /// The alternate icon name in the asset catalog; `nil` means the primary `AppIcon`.
    var iconName: String? {
        self == .ember ? nil : "AppIcon-\(title)"
    }

    private static func wrap(_ degrees: Double) -> Double {
        let d = degrees.truncatingRemainder(dividingBy: 360)
        return (d < 0 ? d + 360 : d) / 360
    }
}

/// Holds the chosen accent. Because it is `@Observable`, any view whose body reads
/// `Color.ember` (which reads `accent`) re-renders automatically when the accent changes.
@Observable
final class AppearanceStore {
    static let shared = AppearanceStore()

    private static let key = "ironbell.accent.v1"

    var accent: AccentTheme {
        didSet {
            guard accent != oldValue else { return }
            UserDefaults.standard.set(accent.rawValue, forKey: Self.key)
            let theme = accent
            Task { @MainActor in Self.applyIcon(for: theme) }
        }
    }

    private init() {
        let stored = UserDefaults.standard.string(forKey: Self.key)
        accent = stored.flatMap(AccentTheme.init(rawValue:)) ?? .ember
    }

    /// Switches the home screen icon to match the theme. iOS shows a brief system alert confirming the change.
    @MainActor
    private static func applyIcon(for theme: AccentTheme) {
        let app = UIApplication.shared
        guard app.supportsAlternateIcons, app.alternateIconName != theme.iconName else { return }
        app.setAlternateIconName(theme.iconName) { error in
            if let error {
                print("Could not change app icon: \(error.localizedDescription)")
            }
        }
    }
}
