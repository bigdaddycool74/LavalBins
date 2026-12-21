import Foundation

enum BinType: String, Codable, CaseIterable, Identifiable {
    case trash
    case recycling
    case organics
    case bulky

    var id: String { rawValue }

    var frenchTitle: String {
        switch self {
        case .trash:
            return "Collecte des déchets"
        case .recycling:
            return "Collecte de la récupération"
        case .organics:
            return "Collecte des matières organiques"
        case .bulky:
            return "Encombrants"
        }
    }

    var shortTitle: String {
        switch self {
        case .trash:
            return "Déchets"
        case .recycling:
            return "Récupération"
        case .organics:
            return "Organics"
        case .bulky:
            return "Encombrants"
        }
    }

    var englishSubtitle: String {
        switch self {
        case .trash:
            return "Trash • Black / Charcoal Bin"
        case .recycling:
            return "Recycling • Blue Bin"
        case .organics:
            return "Compost • Brown Bin"
        case .bulky:
            return "2027 • Reservation via Mon Dossier"
        }
    }

    var sfSymbolName: String {
        switch self {
        case .trash:
            return "trash.fill"
        case .recycling:
            return "arrow.3.trianglepath"
        case .organics:
            return "leaf.fill"
        case .bulky:
            return "sofa.fill"
        }
    }

    var isTuesdayRotation: Bool {
        self == .trash || self == .recycling
    }
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light (Day)"
        case .dark: return "Dark (Night)"
        }
    }
}

enum VerificationStatus: Codable, Equatable {
    case neverChecked
    case verified(Date)
    case mismatch(checkedAt: Date, summary: String)
    case unreachable(checkedAt: Date, reason: String)

    var label: String {
        switch self {
        case .neverChecked:
            return "Offline-first (not yet verified)"
        case .verified:
            return "Verified with laval.ca"
        case .mismatch:
            return "Verify on laval.ca"
        case .unreachable:
            return "Offline / Fetch Error"
        }
    }

    var lastCheckedDate: Date? {
        switch self {
        case .neverChecked:
            return nil
        case .verified(let date):
            return date
        case .mismatch(let date, _):
            return date
        case .unreachable(let date, _):
            return date
        }
    }

    var needsWarningBanner: Bool {
        switch self {
        case .mismatch, .unreachable:
            return true
        case .neverChecked, .verified:
            return false
        }
    }

    var detailMessage: String? {
        switch self {
        case .neverChecked:
            return "Using built-in Zone 13 2027 anchor schedule."
        case .verified:
            return "Remote check matches the local Zone schedule."
        case .mismatch(_, let summary):
            return summary
        case .unreachable(_, let reason):
            return reason
        }
    }
}

struct SavedAddress: Codable, Identifiable, Equatable {
    var id: UUID
    var label: String
    var streetAddress: String
    var postalCode: String
    var zone: Int
    var zoneAutoDetected: Bool
    var lastVerifiedAt: Date?
    var verificationStatus: VerificationStatus

    init(
        id: UUID = UUID(),
        label: String,
        streetAddress: String,
        postalCode: String = "",
        zone: Int = AppConstants.defaultZone,
        zoneAutoDetected: Bool = false,
        lastVerifiedAt: Date? = nil,
        verificationStatus: VerificationStatus = .neverChecked
    ) {
        self.id = id
        self.label = label
        self.streetAddress = streetAddress
        self.postalCode = postalCode
        self.zone = min(max(zone, 1), 99)
        self.zoneAutoDetected = zoneAutoDetected
        self.lastVerifiedAt = lastVerifiedAt
        self.verificationStatus = verificationStatus
    }

    var displayAddress: String {
        if postalCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return streetAddress
        }
        return "\(streetAddress), Laval, QC \(postalCode.uppercased())"
    }

    static let defaultHome = SavedAddress(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000013")!,
        label: "Home",
        streetAddress: "1234 Boulevard du Souvenir",
        postalCode: "H7V 1X2",
        zone: AppConstants.defaultZone,
        zoneAutoDetected: false,
        lastVerifiedAt: nil,
        verificationStatus: .neverChecked
    )
}

struct PickupEvent: Identifiable, Equatable {
    let date: Date
    let binType: BinType
    let zone: Int

    var id: String {
        let formatter = ISO8601DateFormatter()
        return "\(binType.rawValue)-\(formatter.string(from: date))-z\(zone)"
    }
}

struct ReminderSettings: Codable, Equatable {
    var isEnabled: Bool
    var hour: Int
    var minute: Int

    static let `default` = ReminderSettings(
        isEnabled: false,
        hour: AppConstants.defaultReminderHour,
        minute: AppConstants.defaultReminderMinute
    )
}

struct SharedSnapshot: Codable, Equatable {
    var addresses: [SavedAddress]
    var activeAddressID: UUID
    var themeID: String
    var appearanceMode: AppearanceMode
    var reminder: ReminderSettings
    var updatedAt: Date

    var activeAddress: SavedAddress {
        addresses.first(where: { $0.id == activeAddressID }) ?? addresses.first ?? .defaultHome
    }

    static let `default` = SharedSnapshot(
        addresses: [.defaultHome],
        activeAddressID: SavedAddress.defaultHome.id,
        themeID: AppTheme.lavalSlate.rawValue,
        appearanceMode: .system,
        reminder: .default,
        updatedAt: Date()
    )
}

enum SimulatedVerifierOverride: String, CaseIterable, Identifiable {
    case none
    case verified
    case mismatch
    case error

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none: return "Live"
        case .verified: return "Verified"
        case .mismatch: return "Mismatch"
        case .error: return "Offline / Error"
        }
    }
}

struct SimulationState: Equatable {
    var isEnabled: Bool = false
    var useSimulatedDate: Bool = false
    var simulatedDate: Date = {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 12
        comps.day = 21
        comps.hour = 9
        return ScheduleEngine.lavalCalendar.date(from: comps) ?? Date()
    }()
    var previewAddress: SavedAddress? = nil
    var verifierOverride: SimulatedVerifierOverride = .none
    var themeOverride: AppTheme? = nil
    var appearanceOverride: AppearanceMode? = nil
}

struct WidgetDebugPreview: Codable, Equatable {
    var snapshot: SharedSnapshot
    var simulatedDate: Date
    var isSimulated: Bool
}
