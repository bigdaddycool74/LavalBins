import Foundation

/// Offline-first schedule engine for Laval, QC (default Zone 13).
///
/// Built-in Zone 13 anchor schedule:
/// - Dec 22, 2026 = Déchets
/// - Dec 29, 2026 = Récupération
/// - Jan 4, 2027 = Récupération, Jan 11, 2027 = Déchets,
///   Jan 18, 2027 = Récupération, Jan 25, 2027 = Déchets (14-day cycle)
///
/// Note: Jan 4/11/18/25, 2027 are Mondays, so the 2027 14-day weekly rotation
/// is anchored to the week starting 2027-01-04 (Tuesday Jan 5 = Récupération,
/// Jan 12 = Déchets, Jan 19 = Récupération, Jan 26 = Déchets), while also
/// honoring each explicit anchor date verbatim.
struct ScheduleEngine {
    static let lavalTimeZone = TimeZone(identifier: "America/Toronto") ?? .current

    static var lavalCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = lavalTimeZone
        calendar.firstWeekday = 2 // Monday
        return calendar
    }

    private struct DateKey: Hashable {
        let year: Int
        let month: Int
        let day: Int

        init(_ year: Int, _ month: Int, _ day: Int) {
            self.year = year
            self.month = month
            self.day = day
        }

        init(date: Date, calendar: Calendar) {
            let comps = calendar.dateComponents([.year, .month, .day], from: date)
            self.year = comps.year ?? 0
            self.month = comps.month ?? 0
            self.day = comps.day ?? 0
        }
    }

    private static let zone13ExplicitAnchors: [DateKey: BinType] = [
        DateKey(2026, 12, 22): .trash,      // Dec 22, 2026 = Déchets
        DateKey(2026, 12, 29): .recycling,  // Dec 29, 2026 = Récupération
        DateKey(2027, 1, 4): .recycling,    // Jan 4, 2027 = Récupération
        DateKey(2027, 1, 11): .trash,       // Jan 11, 2027 = Déchets
        DateKey(2027, 1, 18): .recycling,   // Jan 18, 2027 = Récupération
        DateKey(2027, 1, 25): .trash        // Jan 25, 2027 = Déchets
    ]

    private static let anchor2027Date: Date = {
        var comps = DateComponents()
        comps.year = 2027
        comps.month = 1
        comps.day = 4
        comps.hour = 0
        comps.minute = 0
        comps.second = 0
        return lavalCalendar.date(from: comps)!
    }()

    let calendar: Calendar

    init(calendar: Calendar = ScheduleEngine.lavalCalendar) {
        self.calendar = calendar
    }

    /// Returns the Tuesday alternating bin type for a given date and zone.
    /// Zone 13 uses the built-in 2026/2027 anchor schedule directly;
    /// other zones fall back deterministically to the same 14-day cadence.
    func tuesdayBinType(for date: Date, zone: Int = AppConstants.defaultZone) -> BinType {
        let dayStart = calendar.startOfDay(for: date)
        let key = DateKey(date: dayStart, calendar: calendar)

        if zone == AppConstants.defaultZone, let explicit = Self.zone13ExplicitAnchors[key] {
            return explicit
        }

        let dayDiff = calendar.dateComponents([.day], from: Self.anchor2027Date, to: dayStart).day ?? 0
        if dayDiff >= 0 {
            let weekIndex = dayDiff / 7
            return (weekIndex % 2 == 0) ? .recycling : .trash
        } else {
            // Prior to 2027-01-04, keep continuity with Dec 22 = Déchets, Dec 29 = Récupération.
            let dec22 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 22))!
            let decDiff = calendar.dateComponents([.day], from: dec22, to: dayStart).day ?? 0
            let weekIndex = Int(floor(Double(decDiff) / 7.0))
            let positiveParity = ((weekIndex % 2) + 2) % 2
            return (positiveParity == 0) ? .trash : .recycling
        }
    }

    /// Returns the next pickup date matching the target weekday (1 = Sun ... 3 = Tue, 5 = Thu)
    /// on or after `referenceDate`.
    func nextWeekday(_ weekday: Int, onOrAfter referenceDate: Date) -> Date {
        let start = calendar.startOfDay(for: referenceDate)
        let currentWeekday = calendar.component(.weekday, from: start)
        let delta = (weekday - currentWeekday + 7) % 7
        return calendar.date(byAdding: .day, value: delta, to: start) ?? start
    }

    /// Returns the next Tuesday collection event on or after `referenceDate`.
    func nextTuesdayPickup(from referenceDate: Date = Date(), zone: Int = AppConstants.defaultZone) -> PickupEvent {
        let date = nextWeekday(3, onOrAfter: referenceDate)
        return PickupEvent(date: date, binType: tuesdayBinType(for: date, zone: zone), zone: zone)
    }

    /// Returns the following Tuesday collection event (7 days after `nextTuesdayPickup`).
    func followingTuesdayPickup(from referenceDate: Date = Date(), zone: Int = AppConstants.defaultZone) -> PickupEvent {
        let first = nextTuesdayPickup(from: referenceDate, zone: zone)
        let nextDate = calendar.date(byAdding: .day, value: 7, to: first.date) ?? first.date
        return PickupEvent(date: nextDate, binType: tuesdayBinType(for: nextDate, zone: zone), zone: zone)
    }

    /// Returns the next Thursday organics collection event on or after `referenceDate`.
    func nextOrganicsPickup(from referenceDate: Date = Date(), zone: Int = AppConstants.defaultZone) -> PickupEvent {
        let date = nextWeekday(5, onOrAfter: referenceDate)
        return PickupEvent(date: date, binType: .organics, zone: zone)
    }

    /// Generates upcoming Tuesday and Thursday pickups for the next `weeks` weeks.
    func upcomingSchedule(
        from referenceDate: Date = Date(),
        weeks: Int = 8,
        zone: Int = AppConstants.defaultZone
    ) -> [PickupEvent] {
        var events: [PickupEvent] = []
        let firstTuesday = nextTuesdayPickup(from: referenceDate, zone: zone).date
        let firstThursday = nextOrganicsPickup(from: referenceDate, zone: zone).date

        for week in 0..<max(weeks, 1) {
            if let tuesday = calendar.date(byAdding: .day, value: week * 7, to: firstTuesday) {
                events.append(PickupEvent(date: tuesday, binType: tuesdayBinType(for: tuesday, zone: zone), zone: zone))
            }
            if let thursday = calendar.date(byAdding: .day, value: week * 7, to: firstThursday) {
                events.append(PickupEvent(date: thursday, binType: .organics, zone: zone))
            }
        }

        return events.sorted(by: { $0.date < $1.date })
    }

    /// Human-readable countdown string relative to `referenceDate`.
    func countdownText(to pickupDate: Date, from referenceDate: Date = Date()) -> String {
        let start = calendar.startOfDay(for: referenceDate)
        let target = calendar.startOfDay(for: pickupDate)
        let days = calendar.dateComponents([.day], from: start, to: target).day ?? 0

        switch days {
        case ..<0: return "Past"
        case 0: return "Today"
        case 1: return "Tomorrow"
        default: return "In \(days) days"
        }
    }

    /// Builds a formatted date string using the Laval time zone.
    func formattedDate(_ date: Date, style: DateFormatter.Style = .medium) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateStyle = style
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    func formattedWeekdayAndDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }
}
