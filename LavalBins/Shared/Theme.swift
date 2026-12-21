import SwiftUI

enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case lavalSlate
    case civicBlue
    case nordicFrost
    case compostForest

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lavalSlate: return "Laval Slate"
        case .civicBlue: return "Civic Blue"
        case .nordicFrost: return "Nordic Frost"
        case .compostForest: return "Compost Forest"
        }
    }

    var description: String {
        switch self {
        case .lavalSlate: return "Graphite civic base with crisp recycling blue"
        case .civicBlue: return "Municipal azure inspired by Laval Transit"
        case .nordicFrost: return "Cool steel-cyan palette for winter mornings"
        case .compostForest: return "Deep cedar and leaf tones for organics focus"
        }
    }

    var accentColor: Color {
        switch self {
        case .lavalSlate: return Color(red: 0.14, green: 0.49, blue: 0.78)
        case .civicBlue: return Color(red: 0.04, green: 0.44, blue: 0.85)
        case .nordicFrost: return Color(red: 0.13, green: 0.62, blue: 0.72)
        case .compostForest: return Color(red: 0.18, green: 0.56, blue: 0.36)
        }
    }

    var badgeColor: Color {
        switch self {
        case .lavalSlate: return Color(red: 0.96, green: 0.62, blue: 0.12)
        case .civicBlue: return Color(red: 0.98, green: 0.70, blue: 0.15)
        case .nordicFrost: return Color(red: 0.92, green: 0.58, blue: 0.18)
        case .compostForest: return Color(red: 0.88, green: 0.60, blue: 0.16)
        }
    }

    var heroGradientStart: Color {
        switch self {
        case .lavalSlate: return Color(red: 0.13, green: 0.20, blue: 0.30)
        case .civicBlue: return Color(red: 0.05, green: 0.30, blue: 0.62)
        case .nordicFrost: return Color(red: 0.10, green: 0.34, blue: 0.46)
        case .compostForest: return Color(red: 0.11, green: 0.30, blue: 0.22)
        }
    }

    var heroGradientEnd: Color {
        switch self {
        case .lavalSlate: return Color(red: 0.12, green: 0.44, blue: 0.66)
        case .civicBlue: return Color(red: 0.10, green: 0.55, blue: 0.82)
        case .nordicFrost: return Color(red: 0.18, green: 0.56, blue: 0.66)
        case .compostForest: return Color(red: 0.20, green: 0.50, blue: 0.34)
        }
    }

    func cardTint(for binType: BinType) -> Color {
        switch binType {
        case .recycling:
            return accentColor
        case .trash:
            return Color(red: 0.18, green: 0.21, blue: 0.26)
        case .organics:
            return Color(red: 0.46, green: 0.32, blue: 0.20)
        case .bulky:
            return badgeColor
        }
    }

    static func from(id: String) -> AppTheme {
        AppTheme(rawValue: id) ?? .lavalSlate
    }
}

extension AppearanceMode {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
