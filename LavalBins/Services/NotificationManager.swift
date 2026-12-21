import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let scheduleEngine: ScheduleEngine
    private let identifierPrefix = "lavalbins.monday.reminder"

    init(scheduleEngine: ScheduleEngine = ScheduleEngine()) {
        self.scheduleEngine = scheduleEngine
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func rescheduleMondayReminders(
        for address: SavedAddress,
        settings: ReminderSettings,
        now: Date = Date()
    ) async {
        // Remove previously queued LavalBins reminders first.
        let pending = await center.pendingNotificationRequests()
        let toRemove = pending
            .map(\.identifier)
            .filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: toRemove)

        guard settings.isEnabled else { return }

        let granted = await requestAuthorization()
        guard granted else { return }

        let calendar = scheduleEngine.calendar
        // Schedule up to 8 upcoming Monday evening reminders so each notification
        // names the exact Tuesday bin (Déchets vs Récupération).
        let upcomingTuesdays = scheduleEngine
            .upcomingSchedule(from: now, weeks: 8, zone: address.zone)
            .filter { $0.binType.isTuesdayRotation }

        for event in upcomingTuesdays {
            guard let monday = calendar.date(byAdding: .day, value: -1, to: event.date) else { continue }
            var triggerComponents = calendar.dateComponents([.year, .month, .day], from: monday)
            triggerComponents.hour = settings.hour
            triggerComponents.minute = settings.minute
            triggerComponents.second = 0

            guard let fireDate = calendar.date(from: triggerComponents), fireDate > now else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Tomorrow: \(event.binType.shortTitle) (Zone \(address.zone))"
            content.body = "Put out your \(event.binType.frenchTitle) bin for \(address.label)."
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)
            let id = "\(identifierPrefix).\(event.id)"
            let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

            try? await center.add(request)
        }
    }
}
