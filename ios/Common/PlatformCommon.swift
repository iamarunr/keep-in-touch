import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// The iPhone and Mac differences that the app and its widgets both need. Everything else that
// differs between the two is in the app's `Platform.swift`.

extension Color {
    /// One colour with a value for light and dark, and for each with Increase Contrast turned on.
    /// Values are 0xRRGGBB.
    static func adaptive(_ light: UInt32, _ dark: UInt32, contrast lightHC: UInt32? = nil, _ darkHC: UInt32? = nil) -> Color {
        #if os(watchOS)
        // The Watch is always dark, and has no colours that change by themselves.
        Color(uiColor: UIColor(hex: dark))
        #elseif os(macOS)
        Color(nsColor: NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua])
            switch match {
            case .darkAqua: return NSColor(hex: dark)
            case .accessibilityHighContrastAqua: return NSColor(hex: lightHC ?? light)
            case .accessibilityHighContrastDarkAqua: return NSColor(hex: darkHC ?? dark)
            default: return NSColor(hex: light)
            }
        })
        #else
        Color(uiColor: UIColor { traits in
            let high = traits.accessibilityContrast == .high
            if traits.userInterfaceStyle == .dark { return UIColor(hex: high ? (darkHC ?? dark) : dark) }
            return UIColor(hex: high ? (lightHC ?? light) : light)
        })
        #endif
    }
}

#if os(macOS)
private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
#else
private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
#endif

/// The place the app and its widgets can both read and write: an app group, on iPhone and iPad.
/// The Mac has no widgets yet, so there the app keeps everything to itself as before.
enum SharedPlace {
    /// True inside the widget extension.
    static let inWidgets = Bundle.main.bundleURL.pathExtension == "appex"

    /// The app's bundle ID, also when asked from inside the widgets ("<app>.widgets"), the Watch
    /// app ("<app>.watchkitapp") or the Watch's own widgets ("<app>.watchkitapp.widgets").
    static var appBundleID: String {
        var parts = (Bundle.main.bundleIdentifier ?? "").split(separator: ".")
        if inWidgets, !parts.isEmpty { parts.removeLast() }
        if parts.last == "watchkitapp" { parts.removeLast() }
        return parts.joined(separator: ".")
    }

    static var groupID: String { "group." + appBundleID }

    /// The shared folder; nil on Mac, or when the app group isn't set up for this build.
    static var folder: URL? {
        #if os(macOS)
        nil
        #else
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
        #endif
    }

    /// Settings the widgets can read. The app's own settings when there is no shared place.
    static let defaults: UserDefaults = {
        #if os(macOS)
        .standard
        #else
        folder == nil ? .standard : (UserDefaults(suiteName: groupID) ?? .standard)
        #endif
    }()
}
