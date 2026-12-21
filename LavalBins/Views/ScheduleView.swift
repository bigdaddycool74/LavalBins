import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.openURL) private var openURL

    var body: some View {
        let theme = appState.activeTheme
        let events = appState.upcomingEvents(weeks: 10)

        List {
            if appState.isSimulationActive {
                Section {
                    SimulationModeBanner(
                        dateText: appState.simulation.useSimulatedDate
                            ? "Clock overridden: \(appState.scheduleEngine.formattedDate(appState.effectiveDate))"
                            : "Live clock with QA overrides",
                        onReset: {
                            appState.resetSimulationAndLiveWidget()
                        }
                    )
                    .listRowInsets(EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6))
                    .listRowBackground(Color.clear)
                }
            }

            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.effectiveAddress.label)
                            .font(.headline)
                        Text(appState.effectiveAddress.displayAddress)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    ZoneBadgeView(zone: appState.effectiveAddress.zone, theme: theme)
                }
            } header: {
                Text("Active Location")
            }

            Section {
                ForEach(events) { event in
                    HStack(spacing: 12) {
                        BinIconCircle(binType: event.binType, theme: theme, size: 38)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.binType.frenchTitle)
                                .font(.subheadline.weight(.semibold))
                            Text(appState.scheduleEngine.formattedWeekdayAndDate(event.date))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(appState.scheduleEngine.countdownText(to: event.date, from: appState.effectiveDate))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Upcoming 10 Weeks")
            } footer: {
                Text("Built-in Zone 13 anchor schedule: Dec 22, 2026 (Déchets), Dec 29, 2026 (Récupération), then 14-day cycle from Jan 4, 2027 (Récupération).")
            }

            Section("Official Links") {
                Button {
                    openURL(AppConstants.lavalAddressSearchURL)
                } label: {
                    Label("Search by Address (laval.ca)", systemImage: "magnifyingglass")
                }

                Button {
                    openURL(AppConstants.lavalCollectionsURL)
                } label: {
                    Label("Collectes & Calendar", systemImage: "calendar")
                }

                Button {
                    openURL(AppConstants.lavalBulkyItemsURL)
                } label: {
                    Label("Encombrants (Mon Dossier)", systemImage: "sofa")
                }
            }
        }
        .navigationTitle("Schedule")
    }
}
