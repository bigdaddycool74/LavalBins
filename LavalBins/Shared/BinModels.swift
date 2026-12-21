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

    var shortBinLabel: String {
        switch self {
        case .trash:
            return "Black / Charcoal Bin"
        case .recycling:
            return "Blue Bin"
        case .organics:
            return "Brown Bin"
        case .bulky:
            return "Reservation"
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
    case confirmed(Date)
    case unverifiedDynamic(checkedAt: Date, summary: String)
    case failed(checkedAt: Date, reason: String)

    private enum CodingKeys: String, CodingKey {
        case type
        case date
        case message
    }

    init(from decoder: Decoder) throws {
        // Support legacy synthesized enum payloads seamlessly
        if let legacy = try? decoder.container(keyedBy: LegacyCodingKeys.self) {
            if legacy.contains(.verified),
               let nested = try? legacy.nestedContainer(keyedBy: LegacyValueKeys.self, forKey: .verified),
               let date = try? nested.decode(Date.self, forKey: ._0) {
                self = .confirmed(date)
                return
            }
            if legacy.contains(.mismatch),
               let nested = try? legacy.nestedContainer(keyedBy: LegacyMismatchKeys.self, forKey: .mismatch),
               let date = try? nested.decode(Date.self, forKey: .checkedAt),
               let summary = try? nested.decode(String.self, forKey: .summary) {
                self = .unverifiedDynamic(checkedAt: date, summary: summary)
                return
            }
            if legacy.contains(.unreachable),
               let nested = try? legacy.nestedContainer(keyedBy: LegacyUnreachableKeys.self, forKey: .unreachable),
               let date = try? nested.decode(Date.self, forKey: .checkedAt),
               let reason = try? nested.decode(String.self, forKey: .reason) {
                self = .failed(checkedAt: date, reason: reason)
                return
            }
            if legacy.contains(.neverChecked) {
                self = .neverChecked
                return
            }
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "confirmed":
            let date = try container.decode(Date.self, forKey: .date)
            self = .confirmed(date)
        case "unverifiedDynamic":
            let date = try container.decode(Date.self, forKey: .date)
            let summary = try container.decode(String.self, forKey: .message)
            self = .unverifiedDynamic(checkedAt: date, summary: summary)
        case "failed":
            let date = try container.decode(Date.self, forKey: .date)
            let reason = try container.decode(String.self, forKey: .message)
            self = .failed(checkedAt: date, reason: reason)
        default:
            self = .neverChecked
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .neverChecked:
            try container.encode("neverChecked", forKey: .type)
        case .confirmed(let date):
            try container.encode("confirmed", forKey: .type)
            try container.encode(date, forKey: .date)
        case .unverifiedDynamic(let date, let summary):
            try container.encode("unverifiedDynamic", forKey: .type)
            try container.encode(date, forKey: .date)
            try container.encode(summary, forKey: .message)
        case .failed(let date, let reason):
            try container.encode("failed", forKey: .type)
            try container.encode(date, forKey: .date)
            try container.encode(reason, forKey: .message)
        }
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case neverChecked, verified, mismatch, unreachable
    }
    private enum LegacyValueKeys: String, CodingKey { case _0 }
    private enum LegacyMismatchKeys: String, CodingKey { case checkedAt, summary }
    private enum LegacyUnreachableKeys: String, CodingKey { case checkedAt, reason }

    var label: String {
        switch self {
        case .neverChecked:
            return "Offline-first (not yet confirmed)"
        case .confirmed:
            return "Confirmed with laval.ca"
        case .unverifiedDynamic:
            return "Local schedule active • Dynamic lookup"
        case .failed:
            return "Verification Failed"
        }
    }

    func label(for zone: Int) -> String {
        switch self {
        case .unverifiedDynamic:
            return "Local Zone \(zone) schedule active • Dynamic lookup"
        default:
            return label
        }
    }

    func compactLabel(for zone: Int) -> String {
        switch self {
        case .neverChecked, .unverifiedDynamic:
            return "Local Zone \(zone)"
        case .confirmed:
            return "Confirmed"
        case .failed:
            return "Verification Failed"
        }
    }

    func sourceBadgeText(for zone: Int) -> String {
        switch self {
        case .confirmed:
            return "Confirmed"
        case .neverChecked, .unverifiedDynamic, .failed:
            return "Offline Fallback (Zone \(zone))"
        }
    }

    var isConfirmed: Bool {
        if case .confirmed = self { return true }
        return false
    }

    var lastCheckedDate: Date? {
        switch self {
        case .neverChecked:
            return nil
        case .confirmed(let date):
            return date
        case .unverifiedDynamic(let date, _):
            return date
        case .failed(let date, _):
            return date
        }
    }

    var needsWarningBanner: Bool {
        if case .failed = self { return true }
        return false
    }

    var showsInfoBanner: Bool {
        if case .unverifiedDynamic = self { return true }
        return false
    }

    var showsBanner: Bool {
        needsWarningBanner || showsInfoBanner
    }

    /// Deterministic key used to persist banner dismissal per address and exact status.
    var dismissalKey: String {
        switch self {
        case .neverChecked:
            return "neverChecked"
        case .confirmed(let date):
            return "confirmed:\(Int(date.timeIntervalSince1970))"
        case .unverifiedDynamic(let date, _):
            return "unverifiedDynamic:\(Int(date.timeIntervalSince1970))"
        case .failed(let date, let reason):
            return "failed:\(Int(date.timeIntervalSince1970)):\(reason)"
        }
    }

    var detailMessage: String? {
        switch self {
        case .neverChecked:
            return "Using built-in Zone 13 2027 anchor schedule."
        case .confirmed:
            return "Confirmed with laval.ca."
        case .unverifiedDynamic(_, let summary):
            return summary
        case .failed(_, let reason):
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

    /// Normalized street + sector query matching laval.ca's address search input format.
    /// Example: "255, Boulevard de la Concorde Ouest, Laval-des-Rapides, Laval, QC H7N 2A1"
    /// -> "255, Boulevard de la Concorde Ouest, Laval-des-Rapides"
    var lavalLookupQuery: String {
        let trimmed = streetAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        var parts = trimmed
            .components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // Strip trailing city / province / postal segments (e.g., "Laval", "QC H7N 2A1", "Québec")
        while let last = parts.last {
            let normalized = last
                .lowercased()
                .replacingOccurrences(of: ".", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let isCity = normalized == "laval"
            let isProvince = normalized == "qc" || normalized == "quebec" || normalized == "québec"
            let hasPostal = normalized.range(of: #"\b[a-z]\d[a-z]\s?\d[a-z]\d\b"#, options: .regularExpression) != nil
            let startsWithProvince = normalized.hasPrefix("qc ") || normalized.hasPrefix("quebec ") || normalized.hasPrefix("québec ")

            if isCity || isProvince || (hasPostal && parts.count > 1) || startsWithProvince {
                parts.removeLast()
            } else {
                break
            }
        }

        // Also strip any trailing postal code glued onto the end without a comma
        if var last = parts.last,
           let range = last.range(of: #"\s+[A-Za-z]\d[A-Za-z]\s?\d[A-Za-z]\d$"#, options: .regularExpression) {
            last.removeSubrange(range)
            parts[parts.count - 1] = last.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let cleaned = parts.filter { !$0.isEmpty }.joined(separator: ", ")
        return cleaned.isEmpty ? trimmed : cleaned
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
    case confirmed
    case unverifiedDynamic
    case error

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none: return "Live"
        case .confirmed: return "Confirmed"
        case .unverifiedDynamic: return "Dynamic"
        case .error: return "Failed"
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
