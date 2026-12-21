import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var snapshot: SharedSnapshot
    @Published var simulation = SimulationState()
    @Published var isVerifying = false
    @Published var statusToast: String?
    @Published private(set) var dismissedBannerKeys: [String: String]

    private static let dismissedBannersDefaultsKey = "lavalbins.dismissedVerificationBannerKeys"

    let scheduleEngine: ScheduleEngine
    private let store: SharedStore
    private let verifier: ScheduleVerifier
    private let zoneResolver: ZoneResolver
    private let notificationManager: NotificationManager

    init(
        store: SharedStore = .shared,
        scheduleEngine: ScheduleEngine = ScheduleEngine(),
        verifier: ScheduleVerifier = ScheduleVerifier(),
        zoneResolver: ZoneResolver = ZoneResolver(),
        notificationManager: NotificationManager = .shared
    ) {
        self.store = store
        self.scheduleEngine = scheduleEngine
        self.verifier = verifier
        self.zoneResolver = zoneResolver
        self.notificationManager = notificationManager
        self.snapshot = store.loadSnapshot()
        self.dismissedBannerKeys = (UserDefaults.standard.dictionary(forKey: Self.dismissedBannersDefaultsKey) as? [String: String]) ?? [:]
    }

    func shouldShowVerificationBanner(for address: SavedAddress) -> Bool {
        guard address.verificationStatus.showsBanner else { return false }
        return dismissedBannerKeys[address.id.uuidString] != address.verificationStatus.dismissalKey
    }

    func dismissVerificationBanner(for address: SavedAddress) {
        dismissedBannerKeys[address.id.uuidString] = address.verificationStatus.dismissalKey
        UserDefaults.standard.set(dismissedBannerKeys, forKey: Self.dismissedBannersDefaultsKey)
    }

    private func clearDismissedBanner(for addressID: UUID) {
        if dismissedBannerKeys.removeValue(forKey: addressID.uuidString) != nil {
            UserDefaults.standard.set(dismissedBannerKeys, forKey: Self.dismissedBannersDefaultsKey)
        }
    }

    private func clearAllDismissedBanners() {
        dismissedBannerKeys = [:]
        UserDefaults.standard.removeObject(forKey: Self.dismissedBannersDefaultsKey)
    }

    var isSimulationActive: Bool {
        simulation.isEnabled
    }

    var effectiveDate: Date {
        if simulation.isEnabled && simulation.useSimulatedDate {
            return simulation.simulatedDate
        }
        return Date()
    }

    var activeAddress: SavedAddress {
        snapshot.activeAddress
    }

    var effectiveAddress: SavedAddress {
        var address = (simulation.isEnabled ? simulation.previewAddress : nil) ?? snapshot.activeAddress
        if simulation.isEnabled {
            switch simulation.verifierOverride {
            case .none:
                break
            case .confirmed:
                address.verificationStatus = .confirmed(effectiveDate)
            case .unverifiedDynamic:
                address.verificationStatus = .unverifiedDynamic(
                    checkedAt: effectiveDate,
                    summary: "Simulated dynamic lookup: Local Zone \(address.zone) schedule active • Dynamic lookup. Open in-app verification to confirm."
                )
            case .error:
                address.verificationStatus = .failed(
                    checkedAt: effectiveDate,
                    reason: "Simulated HTTP 503 error from laval.ca. Local Zone \(address.zone) schedule preserved."
                )
            }
        }
        return address
    }

    var activeTheme: AppTheme {
        if simulation.isEnabled, let override = simulation.themeOverride {
            return override
        }
        return AppTheme.from(id: snapshot.themeID)
    }

    var appearanceMode: AppearanceMode {
        if simulation.isEnabled, let override = simulation.appearanceOverride {
            return override
        }
        return snapshot.appearanceMode
    }

    var nextTuesdayPickup: PickupEvent {
        scheduleEngine.nextTuesdayPickup(from: effectiveDate, zone: effectiveAddress.zone)
    }

    var followingTuesdayPickup: PickupEvent {
        scheduleEngine.followingTuesdayPickup(from: effectiveDate, zone: effectiveAddress.zone)
    }

    var nextOrganicsPickup: PickupEvent {
        scheduleEngine.nextOrganicsPickup(from: effectiveDate, zone: effectiveAddress.zone)
    }

    func upcomingEvents(weeks: Int = 8) -> [PickupEvent] {
        scheduleEngine.upcomingSchedule(from: effectiveDate, weeks: weeks, zone: effectiveAddress.zone)
    }

    func setTheme(_ theme: AppTheme) {
        snapshot.themeID = theme.rawValue
        persistAndReloadWidgets()
    }

    func setAppearanceMode(_ mode: AppearanceMode) {
        snapshot.appearanceMode = mode
        persistAndReloadWidgets()
    }

    func setActiveAddress(_ address: SavedAddress) {
        snapshot.activeAddressID = address.id
        persistAndReloadWidgets()
        Task {
            await notificationManager.rescheduleMondayReminders(for: activeAddress, settings: snapshot.reminder)
        }
    }

    func saveAddress(_ address: SavedAddress, makeActive: Bool = false) {
        var updated = address
        updated.zone = ZoneResolver.clampZone(updated.zone)

        if let index = snapshot.addresses.firstIndex(where: { $0.id == updated.id }) {
            snapshot.addresses[index] = updated
        } else {
            snapshot.addresses.append(updated)
        }

        if makeActive || snapshot.addresses.count == 1 {
            snapshot.activeAddressID = updated.id
        }

        clearDismissedBanner(for: updated.id)
        persistAndReloadWidgets()
        Task {
            await notificationManager.rescheduleMondayReminders(for: activeAddress, settings: snapshot.reminder)
        }
    }

    func deleteAddress(id: UUID) {
        guard snapshot.addresses.count > 1 else {
            statusToast = "Keep at least one saved address."
            return
        }
        snapshot.addresses.removeAll { $0.id == id }
        if snapshot.activeAddressID == id, let first = snapshot.addresses.first {
            snapshot.activeAddressID = first.id
        }
        persistAndReloadWidgets()
        Task {
            await notificationManager.rescheduleMondayReminders(for: activeAddress, settings: snapshot.reminder)
        }
    }

    func resolveZone(streetAddress: String, postalCode: String, preferredZone: Int? = nil) -> ZoneResolutionResult {
        zoneResolver.resolve(streetAddress: streetAddress, postalCode: postalCode, preferredZone: preferredZone)
    }

    func updateReminder(_ settings: ReminderSettings) {
        snapshot.reminder = settings
        persistAndReloadWidgets()
        Task {
            await notificationManager.rescheduleMondayReminders(for: activeAddress, settings: settings)
        }
    }

    func confirmActiveAddress(zone: Int? = nil, at date: Date = Date()) {
        let targetID = activeAddress.id
        let confirmedZone: Int
        if let idx = snapshot.addresses.firstIndex(where: { $0.id == targetID }) {
            if let zone {
                snapshot.addresses[idx].zone = ZoneResolver.clampZone(zone)
            }
            snapshot.addresses[idx].lastVerifiedAt = date
            snapshot.addresses[idx].verificationStatus = .confirmed(date)
            confirmedZone = snapshot.addresses[idx].zone
            clearDismissedBanner(for: targetID)
            persistAndReloadWidgets()
        } else {
            confirmedZone = zone ?? activeAddress.zone
        }

        if simulation.verifierOverride != .none {
            simulation.verifierOverride = .none
        }

        statusToast = "Confirmed for Zone \(confirmedZone)."
    }

    func verifyActiveAddressNow() async {
        guard !isVerifying else { return }
        isVerifying = true
        defer { isVerifying = false }

        let target = activeAddress
        let result = await verifier.verify(address: target)
        let checkedAt = result.lastCheckedDate ?? Date()

        if let idx = snapshot.addresses.firstIndex(where: { $0.id == target.id }) {
            snapshot.addresses[idx].lastVerifiedAt = checkedAt
            snapshot.addresses[idx].verificationStatus = result
            if result.needsWarningBanner {
                clearDismissedBanner(for: target.id)
            }
            persistAndReloadWidgets()
        }
    }

    func verifyIfDue() async {
        guard verifier.shouldAutoVerify(address: activeAddress) else { return }
        await verifyActiveAddressNow()
    }

    func resetToZone13Defaults() {
        simulation = SimulationState()
        clearAllDismissedBanners()
        snapshot = store.resetToDefaults()
        WidgetCenter.shared.reloadAllTimelines()
        Task {
            await notificationManager.rescheduleMondayReminders(for: activeAddress, settings: snapshot.reminder)
        }
        statusToast = "Reset to Zone 13 2027 defaults."
    }

    func applyPreviewAddressToSaved() {
        guard let preview = simulation.previewAddress else { return }
        saveAddress(preview, makeActive: true)
        statusToast = "Applied \(preview.label) (Zone \(preview.zone)) to saved addresses."
    }

    func pushSimulationToWidget() {
        var previewSnapshot = snapshot
        let address = effectiveAddress
        if let idx = previewSnapshot.addresses.firstIndex(where: { $0.id == address.id }) {
            previewSnapshot.addresses[idx] = address
        } else {
            previewSnapshot.addresses.append(address)
        }
        previewSnapshot.activeAddressID = address.id
        previewSnapshot.themeID = activeTheme.rawValue
        previewSnapshot.appearanceMode = appearanceMode

        let debugPreview = WidgetDebugPreview(
            snapshot: previewSnapshot,
            simulatedDate: effectiveDate,
            isSimulated: simulation.isEnabled
        )
        store.saveWidgetDebugPreview(debugPreview)
        WidgetCenter.shared.reloadAllTimelines()
        statusToast = "Pushed QA preview to Widget App Group."
    }

    func resetSimulationAndLiveWidget() {
        simulation = SimulationState()
        store.clearWidgetDebugPreview()
        WidgetCenter.shared.reloadAllTimelines()
        statusToast = "Returned to real clock & live data."
    }

    private func persistAndReloadWidgets() {
        store.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
