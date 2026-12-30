import Foundation

/// The sign shown next to amounts. The raw text is what gets saved on the phone.
enum Currency: String, CaseIterable, Codable {
    case usd = "USD"
    case cad = "CAD"
    case eur = "EUR"
    case gbp = "GBP"
    case php = "PHP"

    var symbol: String {
        switch self {
        case .usd, .cad: return "$"
        case .eur: return "€"
        case .gbp: return "£"
        case .php: return "₱"
        }
    }

    /// The name in the Settings menu, like USD ($).
    var label: String { "\(rawValue) (\(symbol))" }
}
