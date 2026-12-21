import SwiftUI
import WidgetKit

struct LavalBinsWidgetEntry: TimelineEntry {
    let date: Date
    let address: SavedAddress
    let theme: AppTheme
    let nextTuesday: PickupEvent
    let followingTuesday: PickupEvent
    let nextOrganics: PickupEvent
    let countdown: String
    let isSimulated: Bool
}

struct LavalBinsTimelineProvider: TimelineProvider {
    private let store = SharedStore.shared
    private let engine = ScheduleEngine()

    func placeholder(in context: Context) -> LavalBinsWidgetEntry {
        makeEntry(from: .default, at: Date(), isSimulated: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (LavalBinsWidgetEntry) -> Void) {
        if let preview = store.loadWidgetDebugPreview() {
            completion(makeEntry(from: preview.snapshot, at: preview.simulatedDate, isSimulated: preview.isSimulated))
            return
        }
        let snapshot = store.loadSnapshot()
        completion(makeEntry(from: snapshot, at: Date(), isSimulated: false))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LavalBinsWidgetEntry>) -> Void) {
        let now = Date()
        let entry: LavalBinsWidgetEntry
        if let preview = store.loadWidgetDebugPreview() {
            entry = makeEntry(from: preview.snapshot, at: preview.simulatedDate, isSimulated: preview.isSimulated)
        } else {
            let snapshot = store.loadSnapshot()
            entry = makeEntry(from: snapshot, at: now, isSimulated: false)
        }

        // Refresh shortly after local midnight so countdowns and bin rotation stay accurate.
        let calendar = engine.calendar
        let nextMidnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            ?? now.addingTimeInterval(3600 * 6)
        let refreshDate = calendar.date(byAdding: .minute, value: 5, to: nextMidnight) ?? nextMidnight

        let timeline = Timeline(entries: [entry], policy: .after(refreshDate))
        completion(timeline)
    }

    private func makeEntry(from snapshot: SharedSnapshot, at now: Date, isSimulated: Bool) -> LavalBinsWidgetEntry {
        let address = snapshot.activeAddress
        let theme = AppTheme.from(id: snapshot.themeID)
        let nextTuesday = engine.nextTuesdayPickup(from: now, zone: address.zone)
        let followingTuesday = engine.followingTuesdayPickup(from: now, zone: address.zone)
        let nextOrganics = engine.nextOrganicsPickup(from: now, zone: address.zone)
        let countdown = engine.countdownText(to: nextTuesday.date, from: now)

        return LavalBinsWidgetEntry(
            date: now,
            address: address,
            theme: theme,
            nextTuesday: nextTuesday,
            followingTuesday: followingTuesday,
            nextOrganics: nextOrganics,
            countdown: countdown,
            isSimulated: isSimulated
        )
    }
}

struct LavalBinsWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LavalBinsWidgetEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        default:
            mediumView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.address.label.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                if entry.isSimulated {
                    Text("SIM")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Color.purple.opacity(0.85), in: Capsule())
                }
                Spacer(minLength: 4)
                Text("Z\(entry.address.zone)")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(Color(red: 0.08, green: 0.12, blue: 0.18))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(entry.theme.badgeColor, in: Capsule())
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(entry.theme.cardTint(for: entry.nextTuesday.binType))
                    Image(systemName: entry.nextTuesday.binType.sfSymbolName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 34, height: 34)

                Text(entry.nextTuesday.binType.shortTitle)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.countdown)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(entry.theme.badgeColor)
                Text(formattedShortDate(entry.nextTuesday.date))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.82))
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [entry.theme.heroGradientStart, entry.theme.heroGradientEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(entry.address.label.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(1)
                    if entry.isSimulated {
                        Text("SIM")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.purple.opacity(0.85), in: Capsule())
                    }
                    Text("Zone \(entry.address.zone)")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(Color(red: 0.08, green: 0.12, blue: 0.18))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(entry.theme.badgeColor, in: Capsule())
                }

                Spacer(minLength: 0)

                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(entry.theme.cardTint(for: entry.nextTuesday.binType))
                        Image(systemName: entry.nextTuesday.binType.sfSymbolName)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 42, height: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.nextTuesday.binType.shortTitle)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(entry.countdown)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(entry.theme.badgeColor)
                    }
                }

                Text(formattedShortDate(entry.nextTuesday.date))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()
                .overlay(.white.opacity(0.22))

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("NEXT TUESDAY")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.68))
                    Text(entry.followingTuesday.binType.shortTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(formattedShortDate(entry.followingTuesday.date))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.8))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("THURSDAY ORGANICS")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.68))
                    Text("Compost")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(formattedShortDate(entry.nextOrganics.date))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .frame(width: 118, alignment: .leading)
        }
        .padding(14)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [entry.theme.heroGradientStart, entry.theme.heroGradientEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private func formattedShortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = ScheduleEngine.lavalCalendar
        formatter.timeZone = ScheduleEngine.lavalTimeZone
        formatter.dateFormat = "EEE, MMM d"
        return formatter.string(from: date)
    }
}

struct LavalBinsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConstants.widgetKind, provider: LavalBinsTimelineProvider()) { entry in
            LavalBinsWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("LavalBins")
        .description("Next Tuesday bin collection, Zone badge, and countdown for Laval, QC.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct LavalBinsWidgetBundle: WidgetBundle {
    var body: some Widget {
        LavalBinsWidget()
    }
}
