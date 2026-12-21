import Foundation

struct ZoneResolutionResult: Equatable {
    let zone: Int
    let autoDetected: Bool
    let note: String
}

/// Resolves a Laval civic address / postal code to a collection zone.
/// Deterministically falls back to Zone 13 when offline or unmapped.
struct ZoneResolver {
    private static let knownPostalPrefixZones: [String: Int] = [
        // Common Laval FSAs (non-exhaustive local hints; user can always override 1-99)
        "H7V": 13, // Chomedey central
        "H7W": 13, // Chomedey west
        "H7T": 13, // Chomedey north
        "H7S": 13  // Chomedey east
    ]

    func resolve(streetAddress: String, postalCode: String, preferredZone: Int? = nil) -> ZoneResolutionResult {
        if let preferredZone, (1...99).contains(preferredZone) {
            return ZoneResolutionResult(
                zone: preferredZone,
                autoDetected: false,
                note: "Using manually assigned Zone \(preferredZone)."
            )
        }

        let normalizedPostal = postalCode
            .uppercased()
            .replacingOccurrences(of: " ", with: "")

        if normalizedPostal.count >= 3 {
            let fsa = String(normalizedPostal.prefix(3))
            if let mapped = Self.knownPostalPrefixZones[fsa] {
                return ZoneResolutionResult(
                    zone: mapped,
                    autoDetected: true,
                    note: "Mapped postal area \(fsa) to Zone \(mapped)."
                )
            }
        }

        let lower = streetAddress.lowercased()
        if lower.contains("souvenir") || lower.contains("chomedey") || lower.contains("samson") {
            return ZoneResolutionResult(
                zone: AppConstants.defaultZone,
                autoDetected: true,
                note: "Matched local Laval hint to Zone \(AppConstants.defaultZone)."
            )
        }

        return ZoneResolutionResult(
            zone: AppConstants.defaultZone,
            autoDetected: false,
            note: "Offline fallback applied: Zone \(AppConstants.defaultZone). Confirm on laval.ca if needed."
        )
    }

    static func clampZone(_ value: Int) -> Int {
        min(max(value, 1), 99)
    }
}
