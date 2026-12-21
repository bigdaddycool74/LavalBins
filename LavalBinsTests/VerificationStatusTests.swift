import XCTest
@testable import LavalBins

private struct MockURLSessionFetching: URLSessionFetching {
    let handler: (URL) async throws -> (Data, URLResponse)

    func data(from url: URL) async throws -> (Data, URLResponse) {
        try await handler(url)
    }
}

final class VerificationStatusTests: XCTestCase {
    func testLookupQueryNormalizationStripsCityProvinceAndPostal() {
        let address = SavedAddress(
            label: "Home",
            streetAddress: "255, Boulevard de la Concorde Ouest, Laval-des-Rapides, Laval, QC H7N 2A1",
            postalCode: "H7N 2A1",
            zone: 13
        )
        XCTAssertEqual(
            address.lavalLookupQuery,
            "255, Boulevard de la Concorde Ouest, Laval-des-Rapides"
        )
    }

    func testLookupQueryKeepsStreetAndSectorWhenAlreadyNormalized() {
        let address = SavedAddress(
            label: "Home",
            streetAddress: "255, Boulevard de la Concorde Ouest, Laval-des-Rapides",
            postalCode: "H7N 2A1",
            zone: 13
        )
        XCTAssertEqual(
            address.lavalLookupQuery,
            "255, Boulevard de la Concorde Ouest, Laval-des-Rapides"
        )
    }

    func testSourceBadgeLabelsReflectHonestState() {
        let now = Date()
        XCTAssertEqual(VerificationStatus.confirmed(now).sourceBadgeText(for: 13), "Confirmed")
        XCTAssertEqual(VerificationStatus.neverChecked.sourceBadgeText(for: 13), "Offline Fallback (Zone 13)")
        XCTAssertEqual(
            VerificationStatus.unverifiedDynamic(checkedAt: now, summary: "dynamic").sourceBadgeText(for: 13),
            "Offline Fallback (Zone 13)"
        )
        XCTAssertEqual(
            VerificationStatus.failed(checkedAt: now, reason: "HTTP 500").sourceBadgeText(for: 13),
            "Offline Fallback (Zone 13)"
        )
    }

    func testVerifierReturnsConfirmedWhenZoneAndCollectesPresent() async {
        let mock = MockURLSessionFetching { _ in
            let html = "<html><body>Zone 13 - Collecte des déchets et récupération</body></html>"
            let response = HTTPURLResponse(
                url: AppConstants.lavalAddressSearchURL,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (Data(html.utf8), response)
        }
        let verifier = ScheduleVerifier(session: mock)
        let address = SavedAddress(label: "Home", streetAddress: "255, Boulevard de la Concorde Ouest, Laval-des-Rapides", zone: 13)
        let status = await verifier.verify(address: address)
        XCTAssertTrue(status.isConfirmed)
        XCTAssertFalse(status.needsWarningBanner)
        XCTAssertFalse(status.showsInfoBanner)
    }

    func testVerifierReturnsNeutralUnverifiedDynamicOnDynamicPage() async {
        let mock = MockURLSessionFetching { _ in
            let html = "<html><body><div id='app'>Loading...</div></body></html>"
            let response = HTTPURLResponse(
                url: AppConstants.lavalAddressSearchURL,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (Data(html.utf8), response)
        }
        let verifier = ScheduleVerifier(session: mock)
        let address = SavedAddress(label: "Home", streetAddress: "255, Boulevard de la Concorde Ouest, Laval-des-Rapides", zone: 13)
        let status = await verifier.verify(address: address)
        XCTAssertTrue(status.showsInfoBanner)
        XCTAssertFalse(status.needsWarningBanner)
        XCTAssertEqual(status.label(for: 13), "Local Zone 13 schedule active • Dynamic lookup")
    }

    func testVerifierReturnsFailedWithExactHTTPStatus() async {
        let mock = MockURLSessionFetching { _ in
            let response = HTTPURLResponse(
                url: AppConstants.lavalAddressSearchURL,
                statusCode: 503,
                httpVersion: nil,
                headerFields: nil
            )!
            return (Data(), response)
        }
        let verifier = ScheduleVerifier(session: mock)
        let address = SavedAddress(label: "Home", streetAddress: "255, Boulevard de la Concorde Ouest, Laval-des-Rapides", zone: 13)
        let status = await verifier.verify(address: address)
        XCTAssertTrue(status.needsWarningBanner)
        XCTAssertTrue(status.detailMessage?.contains("HTTP 503") == true)
    }
}
