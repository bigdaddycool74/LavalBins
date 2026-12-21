import XCTest
@testable import LavalBins

final class ZoneResolverTests: XCTestCase {
    private let resolver = ZoneResolver()

    func testOfflineFallbackDefaultsToZone13() {
        let result = resolver.resolve(streetAddress: "999 Unknown St", postalCode: "H7X 9Z9")
        XCTAssertEqual(result.zone, 13)
        XCTAssertFalse(result.autoDetected)
    }

    func testKnownPostalCodeMapsToZone13() {
        let result = resolver.resolve(streetAddress: "123 Main", postalCode: "h7v 1x2")
        XCTAssertEqual(result.zone, 13)
        XCTAssertTrue(result.autoDetected)
    }

    func testPreferredZoneOverridesDetection() {
        let result = resolver.resolve(streetAddress: "123 Main", postalCode: "H7V 1X2", preferredZone: 7)
        XCTAssertEqual(result.zone, 7)
        XCTAssertFalse(result.autoDetected)
    }

    func testClampZoneBounds() {
        XCTAssertEqual(ZoneResolver.clampZone(0), 1)
        XCTAssertEqual(ZoneResolver.clampZone(13), 13)
        XCTAssertEqual(ZoneResolver.clampZone(150), 99)
    }
}
