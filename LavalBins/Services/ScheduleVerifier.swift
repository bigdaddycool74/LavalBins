import Foundation

protocol URLSessionFetching {
    func data(from url: URL) async throws -> (Data, URLResponse)
}

extension URLSession: URLSessionFetching {}

/// Hybrid verifier that checks laval.ca/recherche-par-adresse/ every 10–14 days or on demand.
/// Never silently overwrites local bin schedule logic on partial/failed responses.
final class ScheduleVerifier {
    private let session: URLSessionFetching
    private let scheduleEngine: ScheduleEngine

    init(
        session: URLSessionFetching? = nil,
        scheduleEngine: ScheduleEngine = ScheduleEngine()
    ) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 8
            config.timeoutIntervalForResource = 12
            self.session = URLSession(configuration: config)
        }
        self.scheduleEngine = scheduleEngine
    }

    func shouldAutoVerify(address: SavedAddress, now: Date = Date()) -> Bool {
        guard let lastVerified = address.lastVerifiedAt else {
            return false // Offline-first: wait for user action or first successful check
        }
        let days = scheduleEngine.calendar.dateComponents([.day], from: lastVerified, to: now).day ?? 0
        return days >= AppConstants.verificationIntervalDays
    }

    func verify(address: SavedAddress, now: Date = Date()) async -> VerificationStatus {
        guard var components = URLComponents(url: AppConstants.lavalAddressSearchURL, resolvingAgainstBaseURL: false) else {
            return .unreachable(
                checkedAt: now,
                reason: "Could not build the laval.ca verification URL. Keeping local Zone \(address.zone) schedule."
            )
        }

        let query = address.postalCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? address.streetAddress
            : address.postalCode
        components.queryItems = [URLQueryItem(name: "q", value: query)]

        guard let requestURL = components.url else {
            return .unreachable(
                checkedAt: now,
                reason: "Invalid address query. Keeping local Zone \(address.zone) schedule."
            )
        }

        do {
            let (data, response) = try await session.data(from: requestURL)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
                return .unreachable(
                    checkedAt: now,
                    reason: "laval.ca returned HTTP \(statusCode). Local Zone \(address.zone) schedule unchanged."
                )
            }

            guard let html = String(data: data, encoding: .utf8), !html.isEmpty else {
                return .unreachable(
                    checkedAt: now,
                    reason: "Received an empty response from laval.ca. Please verify manually."
                )
            }

            let lowered = html.lowercased()
            let mentionsZone = lowered.contains("zone \(address.zone)") || lowered.contains("zone&nbsp;\(address.zone)")
            let mentionsCollectes = lowered.contains("déchets") || lowered.contains("dechets") || lowered.contains("récupération") || lowered.contains("recuperation")

            if mentionsZone && mentionsCollectes {
                return .verified(now)
            }

            // laval.ca often renders address lookup results dynamically via JavaScript;
            // treat missing zone/collection markers as a partial check and warn instead of overwriting.
            return .mismatch(
                checkedAt: now,
                summary: "Could not confirm Zone \(address.zone) automatically from laval.ca (dynamic lookup page). Tap to verify manually — local schedule kept."
            )
        } catch {
            return .unreachable(
                checkedAt: now,
                reason: "Unable to reach laval.ca right now (\(error.localizedDescription)). Keeping local Zone \(address.zone) schedule."
            )
        }
    }
}
