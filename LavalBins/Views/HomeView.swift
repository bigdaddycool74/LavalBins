import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.openURL) private var openURL
    @State private var showingVerifySheet = false

    var body: some View {
        let theme = appState.activeTheme
        let address = appState.effectiveAddress
        let nextTuesday = appState.nextTuesdayPickup
        let followingTuesday = appState.followingTuesdayPickup
        let nextOrganics = appState.nextOrganicsPickup

        ScrollView {
            VStack(spacing: 16) {
                if appState.isSimulationActive {
                    SimulationModeBanner(
                        dateText: appState.simulation.useSimulatedDate
                            ? "Clock overridden: \(appState.scheduleEngine.formattedDate(appState.effectiveDate))"
                            : "Live clock with QA overrides",
                        onReset: {
                            appState.resetSimulationAndLiveWidget()
                        }
                    )
                }

                if appState.shouldShowVerificationBanner(for: address) {
                    VerificationBannerView(
                        status: address.verificationStatus,
                        zone: address.zone,
                        onVerifyInApp: {
                            showingVerifySheet = true
                        },
                        onDismiss: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                appState.dismissVerificationBanner(for: address)
                            }
                        }
                    )
                }

                heroCard(address: address, nextTuesday: nextTuesday, theme: theme)

                VStack(spacing: 12) {
                    upcomingRowCard(
                        title: "Following Tuesday",
                        event: followingTuesday,
                        theme: theme
                    )

                    upcomingRowCard(
                        title: "Next Thursday • Organics",
                        event: nextOrganics,
                        theme: theme
                    )

                    encombrantsCard(theme: theme)
                }

                quickActionsSection(address: address, theme: theme)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("LavalBins")
        .sheet(isPresented: $showingVerifySheet) {
            VerifySheet(address: appState.effectiveAddress)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task {
                        await appState.verifyActiveAddressNow()
                    }
                } label: {
                    if appState.isVerifying {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                }
                .accessibilityLabel("Verify schedule now")
            }
        }
    }

    @ViewBuilder
    private func heroCard(address: SavedAddress, nextTuesday: PickupEvent, theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center, spacing: 8) {
                    Text(address.label.uppercased())
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.8))

                    Spacer(minLength: 8)

                    ZoneBadgeView(zone: address.zone, theme: theme)
                }

                Text(address.displayAddress)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()
                .overlay(.white.opacity(0.22))

            HStack(spacing: 14) {
                BinIconCircle(binType: nextTuesday.binType, theme: theme, size: 58)

                VStack(alignment: .leading, spacing: 4) {
                    Text("NEXT TUESDAY COLLECTION")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.75))
                    Text(nextTuesday.binType.frenchTitle)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.85)
                        .lineLimit(2)
                    HStack(spacing: 8) {
                        Text(appState.scheduleEngine.formattedWeekdayAndDate(nextTuesday.date))
                        Text("•")
                        Text(appState.scheduleEngine.countdownText(to: nextTuesday.date, from: appState.effectiveDate))
                            .fontWeight(.bold)
                    }
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.92))
                }
            }

            HStack(spacing: 8) {
                let statusIcon = address.verificationStatus.needsWarningBanner
                    ? "exclamationmark.circle"
                    : (address.verificationStatus.showsInfoBanner ? "info.circle" : "checkmark.shield")
                Label(address.verificationStatus.compactLabel(for: address.zone), systemImage: statusIcon)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 8)
                Text(nextTuesday.binType.shortBinLabel)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .layoutPriority(1)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [theme.heroGradientStart, theme.heroGradientEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 5)
    }

    @ViewBuilder
    private func upcomingRowCard(title: String, event: PickupEvent, theme: AppTheme) -> some View {
        HStack(spacing: 14) {
            BinIconCircle(binType: event.binType, theme: theme, size: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(event.binType.frenchTitle)
                    .font(.headline)
                Text(appState.scheduleEngine.formattedWeekdayAndDate(event.date))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(appState.scheduleEngine.countdownText(to: event.date, from: appState.effectiveDate))
                .font(.caption.weight(.bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(theme.accentColor.opacity(0.14), in: Capsule())
                .foregroundStyle(theme.accentColor)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func encombrantsCard(theme: AppTheme) -> some View {
        HStack(alignment: .top, spacing: 14) {
            BinIconCircle(binType: .bulky, theme: theme, size: 46)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Encombrants (2027)")
                        .font(.headline)
                    Spacer()
                    Text("Reservation")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(theme.badgeColor.opacity(0.22), in: Capsule())
                }
                Text("Bulky item pickups in 2027 are reservation-based via Mon Dossier on laval.ca.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Open Collectes Info") {
                    openURL(AppConstants.lavalCollectionsURL)
                }
                .font(.caption.weight(.semibold))
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func quickActionsSection(address: SavedAddress, theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Actions")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            HStack(spacing: 12) {
                Button {
                    UIPasteboard.general.string = address.lavalLookupQuery
                    appState.statusToast = "Copied lookup address to clipboard."
                } label: {
                    Label("Copy Address", systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Button {
                    showingVerifySheet = true
                } label: {
                    Label("Verify on laval.ca", systemImage: "checkmark.shield")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(theme.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                }
            }
        }
    }
}
