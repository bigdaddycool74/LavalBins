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
            return .failed(
                checkedAt: now,
                reason: "Could not build the laval.ca verification URL. Local Zone \(address.zone) schedule unchanged."
            )
        }

        let normalizedQuery = address.lavalLookupQuery
        let query = normalizedQuery.isEmpty
            ? address.postalCode.trimmingCharacters(in: .whitespacesAndNewlines)
            : normalizedQuery
        if !query.isEmpty {
            components.queryItems = [URLQueryItem(name: "q", value: query)]
        }

        guard let requestURL = components.url else {
            return .failed(
                checkedAt: now,
                reason: "Invalid address query. Local Zone \(address.zone) schedule unchanged."
            )
        }

        do {
            let (data, response) = try await session.data(from: requestURL)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
                return .failed(
                    checkedAt: now,
                    reason: "HTTP \(statusCode) from laval.ca. Local Zone \(address.zone) schedule unchanged."
                )
            }

            guard let html = String(data: data, encoding: .utf8), !html.isEmpty else {
                return .failed(
                    checkedAt: now,
                    reason: "Empty response from laval.ca. Local Zone \(address.zone) schedule unchanged."
                )
            }

            let lowered = html.lowercased()
            let mentionsZone = lowered.contains("zone \(address.zone)") || lowered.contains("zone&nbsp;\(address.zone)")
            let mentionsCollectes = lowered.contains("déchets") || lowered.contains("dechets") || lowered.contains("récupération") || lowered.contains("recuperation")

            if mentionsZone && mentionsCollectes {
                return .confirmed(now)
            }

            // laval.ca renders address lookup results dynamically via JavaScript;
            // report an honest neutral info state instead of a false error.
            return .unverifiedDynamic(
                checkedAt: now,
                summary: "Local Zone \(address.zone) schedule active • Dynamic lookup. Open in-app verification to confirm your address on laval.ca."
            )
        } catch {
            return .failed(
                checkedAt: now,
                reason: "\(error.localizedDescription) Local Zone \(address.zone) schedule unchanged."
            )
        }
    }
}
