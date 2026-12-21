import XCTest
@testable import LavalBins

final class SharedStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: SharedStore!

    override func setUp() {
        super.setUp()
        suiteName = "com.bigdaddycool74.LavalBinsTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        store = SharedStore(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testDefaultSnapshotUsesZone13() {
        let snapshot = store.loadSnapshot()
        XCTAssertEqual(snapshot.activeAddress.zone, 13)
        XCTAssertEqual(snapshot.themeID, AppTheme.lavalSlate.rawValue)
        XCTAssertEqual(snapshot.appearanceMode, .system)
    }

    func testSaveAndLoadRoundTrip() {
        var snapshot = store.loadSnapshot()
        let second = SavedAddress(label: "Duplex", streetAddress: "456 Rue Principale", postalCode: "H7W 2K1", zone: 8)
        snapshot.addresses.append(second)
        snapshot.activeAddressID = second.id
        snapshot.themeID = AppTheme.compostForest.rawValue
        snapshot.appearanceMode = .dark
        store.saveSnapshot(snapshot)

        let loaded = store.loadSnapshot()
        XCTAssertEqual(loaded.addresses.count, 2)
        XCTAssertEqual(loaded.activeAddress.label, "Duplex")
        XCTAssertEqual(loaded.activeAddress.zone, 8)
        XCTAssertEqual(loaded.themeID, AppTheme.compostForest.rawValue)
        XCTAssertEqual(loaded.appearanceMode, .dark)
    }

    func testWidgetDebugPreviewDoesNotMutateLiveSnapshot() {
        let liveSnapshot = store.loadSnapshot()
        var previewSnapshot = liveSnapshot
        previewSnapshot.themeID = AppTheme.nordicFrost.rawValue
        let simulatedDate = Date(timeIntervalSince1970: 1_798_500_000)

        store.saveWidgetDebugPreview(WidgetDebugPreview(
            snapshot: previewSnapshot,
            simulatedDate: simulatedDate,
            isSimulated: true
        ))

        XCTAssertEqual(store.loadSnapshot().themeID, AppTheme.lavalSlate.rawValue)
        XCTAssertEqual(store.loadWidgetDebugPreview()?.snapshot.themeID, AppTheme.nordicFrost.rawValue)
        XCTAssertTrue(store.loadWidgetDebugPreview()?.isSimulated == true)

        store.clearWidgetDebugPreview()
        XCTAssertNil(store.loadWidgetDebugPreview())
    }
}
