import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.openURL) private var openURL

    @State private var editingAddress: SavedAddress?
    @State private var showingNewAddressSheet = false
    @State private var showingResetConfirmation = false
    @State private var showingVerifySheet = false

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = appState.snapshot.reminder.hour
                comps.minute = appState.snapshot.reminder.minute
                return appState.scheduleEngine.calendar.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = appState.scheduleEngine.calendar.dateComponents([.hour, .minute], from: newDate)
                var settings = appState.snapshot.reminder
                settings.hour = comps.hour ?? AppConstants.defaultReminderHour
                settings.minute = comps.minute ?? AppConstants.defaultReminderMinute
                appState.updateReminder(settings)
            }
        )
    }

    private var reminderEnabledBinding: Binding<Bool> {
        Binding(
            get: { appState.snapshot.reminder.isEnabled },
            set: { enabled in
                var settings = appState.snapshot.reminder
                settings.isEnabled = enabled
                appState.updateReminder(settings)
            }
        )
    }

    var body: some View {
        let theme = appState.activeTheme

        Form {
            Section("Appearance") {
                Picker("Mode", selection: Binding(
                    get: { appState.appearanceMode },
                    set: { appState.setAppearanceMode($0) }
                )) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                ForEach(AppTheme.allCases) { option in
                    Button {
                        appState.setTheme(option)
                    } label: {
                        HStack(spacing: 12) {
                            HStack(spacing: 3) {
                                Circle().fill(option.heroGradientStart).frame(width: 14, height: 14)
                                Circle().fill(option.accentColor).frame(width: 14, height: 14)
                                Circle().fill(option.badgeColor).frame(width: 14, height: 14)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.displayName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(option.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if option == theme {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(option.accentColor)
                            }
                        }
                    }
                }
            }

            Section {
                ForEach(appState.snapshot.addresses) { address in
                    let isActive = address.id == appState.snapshot.activeAddressID
                    HStack(spacing: 12) {
                        Button {
                            appState.setActiveAddress(address)
                        } label: {
                            Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isActive ? theme.accentColor : .secondary)
                                .font(.title3)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(address.label)
                                    .font(.subheadline.weight(.semibold))
                                if isActive {
                                    Text("Active")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(theme.accentColor.opacity(0.15), in: Capsule())
                                        .foregroundStyle(theme.accentColor)
                                }
                            }
                            Text(address.displayAddress)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer()

                        ZoneBadgeView(zone: address.zone, theme: theme, compact: true)

                        Button {
                            editingAddress = address
                        } label: {
                            Image(systemName: "pencil")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if appState.snapshot.addresses.count > 1 {
                            Button(role: .destructive) {
                                appState.deleteAddress(id: address.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }

                Button {
                    showingNewAddressSheet = true
                } label: {
                    Label("Add Address", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Addresses & Zones")
            } footer: {
                Text("Each saved address stores its Zone (1–99) with deterministic offline fallback to Zone 13.")
            }

            Section {
                Toggle("Monday Evening Reminder", isOn: reminderEnabledBinding)

                if appState.snapshot.reminder.isEnabled {
                    DatePicker(
                        "Reminder Time",
                        selection: reminderTimeBinding,
                        displayedComponents: .hourAndMinute
                    )
                }
            } header: {
                Text("Reminders")
            } footer: {
                Text("Schedules local notifications on Monday evening naming Tuesday's exact bin (Déchets vs Récupération).")
            }

            Section("Verification") {
                let active = appState.activeAddress
                HStack {
                    Text("Schedule Source")
                    Spacer()
                    Text(active.verificationStatus.sourceBadgeText(for: active.zone))
                        .foregroundStyle(active.verificationStatus.isConfirmed ? .green : .secondary)
                        .font(.subheadline.weight(.semibold))
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(active.verificationStatus.label(for: active.zone))
                            .foregroundStyle(
                                active.verificationStatus.needsWarningBanner
                                    ? .orange
                                    : (active.verificationStatus.isConfirmed ? .green : .secondary)
                            )
                            .font(.subheadline)
                            .multilineTextAlignment(.trailing)
                    }
                    if let detail = active.verificationStatus.detailMessage,
                       active.verificationStatus.showsBanner {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Text("Last Check")
                    Spacer()
                    if let last = active.lastVerifiedAt {
                        Text(last.formatted(date: .abbreviated, time: .shortened))
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        Text("Never")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    }
                }

                Button {
                    Task {
                        await appState.verifyActiveAddressNow()
                    }
                } label: {
                    HStack {
                        Text(appState.isVerifying ? "Checking laval.ca..." : "Verify Now")
                        Spacer()
                        if appState.isVerifying {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                    }
                }
                .disabled(appState.isVerifying)

                Button {
                    showingVerifySheet = true
                } label: {
                    Label("Verify on laval.ca (In-App)", systemImage: "safari")
                }
            }

            Section("Developer") {
                NavigationLink {
                    DebugSimulatorLabView()
                } label: {
                    HStack {
                        Label("Developer / QA Lab", systemImage: "flask.fill")
                        Spacer()
                        if appState.isSimulationActive {
                            Text("SIM")
                                .font(.caption2.weight(.heavy))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.purple.opacity(0.2), in: Capsule())
                                .foregroundStyle(.purple)
                        }
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    showingResetConfirmation = true
                } label: {
                    Label("Reset to Zone 13 2027 Defaults", systemImage: "arrow.counterclockwise")
                }
            } footer: {
                Text("LavalBins \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0") • App Group \(AppConstants.appGroupID)")
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showingNewAddressSheet) {
            NavigationStack {
                AddressEditorView(address: nil) { newAddress, makeActive in
                    appState.saveAddress(newAddress, makeActive: makeActive)
                }
            }
        }
        .sheet(isPresented: $showingVerifySheet) {
            VerifySheet(address: appState.activeAddress)
        }
        .sheet(item: $editingAddress) { existing in
            NavigationStack {
                AddressEditorView(address: existing) { updated, makeActive in
                    appState.saveAddress(updated, makeActive: makeActive)
                }
            }
        }
        .confirmationDialog(
            "Reset to Zone 13 2027 defaults?",
            isPresented: $showingResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset Defaults", role: .destructive) {
                appState.resetToZone13Defaults()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This restores the default Home address (Zone 13), Laval Slate theme, and reminder settings.")
        }
    }
}
