import SwiftUI

/// The choices in Settings. The raw text is what gets saved on the phone.
enum Appearance: String, CaseIterable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    /// Nil follows the iPhone's own setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
