import SwiftUI

struct DebugSimulatorLabView: View {
    @EnvironmentObject private var appState: AppState

    @State private var sampleStreet = "1234 Boulevard du Souvenir"
    @State private var samplePostal = "H7V 1X2"
    @State private var sampleLabel = "QA Sample"
    @State private var sampleZone = AppConstants.defaultZone
    @State private var resolverMessage: String?

    private static let samplePresets: [(label: String, street: String, postal: String, zone: Int)] = [
        ("Chomedey (Z13)", "1234 Boulevard du Souvenir", "H7V 1X2", 13),
        ("Samson (Z13)", "550 Boulevard Samson", "H7W 2J4", 13),
        ("Unmapped Fallback", "999 Avenue Test", "H7X 9Z9", 13),
        ("Custom Zone 7", "210 Rue Laval", "H7N 1A1", 7)
    ]

    private func anchorDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let comps = DateComponents(year: year, month: month, day: day, hour: 9)
        return appState.scheduleEngine.calendar.date(from: comps) ?? Date()
    }

    private func jumpDays(_ delta: Int) {
        appState.simulation.isEnabled = true
        appState.simulation.useSimulatedDate = true
        let base = appState.simulation.simulatedDate
        appState.simulation.simulatedDate = appState.scheduleEngine.calendar.date(byAdding: .day, value: delta, to: base) ?? base
    }

    private func setQuickDate(_ year: Int, _ month: Int, _ day: Int) {
        appState.simulation.isEnabled = true
        appState.simulation.useSimulatedDate = true
        appState.simulation.simulatedDate = anchorDate(year, month, day)
    }

    var body: some View {
        let theme = appState.activeTheme
        let address = appState.effectiveAddress
        let nextTue = appState.nextTuesdayPickup
        let followingTue = appState.followingTuesdayPickup
        let organics = appState.nextOrganicsPickup

        Form {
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
                Toggle("Enable Simulation Mode", isOn: $appState.simulation.isEnabled)
                Toggle("Override Clock (Simulated Date)", isOn: Binding(
                    get: { appState.simulation.useSimulatedDate },
                    set: { newValue in
                        appState.simulation.useSimulatedDate = newValue
                        if newValue { appState.simulation.isEnabled = true }
                    }
                ))

                if appState.simulation.useSimulatedDate {
                    DatePicker(
                        "Simulated Date",
                        selection: $appState.simulation.simulatedDate,
                        displayedComponents: .date
                    )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Quick Jumps")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                        quickJumpButton("Dec 21, '26") { setQuickDate(2026, 12, 21) }
                        quickJumpButton("Dec 22, '26") { setQuickDate(2026, 12, 22) }
                        quickJumpButton("Dec 29, '26") { setQuickDate(2026, 12, 29) }
                        quickJumpButton("Jan 4, '27") { setQuickDate(2027, 1, 4) }
                        quickJumpButton("Jan 11, '27") { setQuickDate(2027, 1, 11) }
                        quickJumpButton("+7 days") { jumpDays(7) }
                        quickJumpButton("+14 days") { jumpDays(14) }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Clock Override")
            } footer: {
                Text("Simulation overrides never modify saved addresses or real lastVerifiedAt unless you explicitly tap Apply to Saved.")
            }

            Section("Verifier State Override") {
                Picker("State", selection: Binding(
                    get: { appState.simulation.verifierOverride },
                    set: { newVal in
                        appState.simulation.verifierOverride = newVal
                        if newVal != .none { appState.simulation.isEnabled = true }
                    }
                )) {
                    ForEach(SimulatedVerifierOverride.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Effective Banner")
                    Spacer()
                    Text(address.verificationStatus.label(for: address.zone))
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(
                            address.verificationStatus.needsWarningBanner
                                ? .orange
                                : (address.verificationStatus.showsInfoBanner ? .blue : .green)
                        )
                }
            }

            Section {
                HStack(spacing: 8) {
                    ForEach(Self.samplePresets, id: \.label) { preset in
                        Button(preset.label) {
                            sampleLabel = preset.label
                            sampleStreet = preset.street
                            samplePostal = preset.postal
                            sampleZone = preset.zone
                            let resolved = appState.resolveZone(streetAddress: preset.street, postalCode: preset.postal)
                            resolverMessage = resolved.note
                        }
                        .font(.caption2.weight(.semibold))
                        .buttonStyle(.bordered)
                    }
                }
                .scrollIndicators(.hidden)

                TextField("Label", text: $sampleLabel)
                TextField("Street address", text: $sampleStreet)
                TextField("Postal code", text: $samplePostal)
                    .textInputAutocapitalization(.characters)

                Stepper("Zone \(sampleZone)", value: $sampleZone, in: 1...99)

                Button {
                    let result = appState.resolveZone(streetAddress: sampleStreet, postalCode: samplePostal)
                    sampleZone = result.zone
                    resolverMessage = result.note
                } label: {
                    Label("Run ZoneResolver", systemImage: "location.magnifyingglass")
                }

                if let resolverMessage {
                    Text(resolverMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 10) {
                    Button {
                        appState.simulation.isEnabled = true
                        appState.simulation.previewAddress = SavedAddress(
                            label: sampleLabel.isEmpty ? "QA Sample" : sampleLabel,
                            streetAddress: sampleStreet,
                            postalCode: samplePostal,
                            zone: sampleZone
                        )
                        appState.statusToast = "Previewing \(sampleLabel) (not saved)."
                    } label: {
                        Text("Preview Only")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        let candidate = SavedAddress(
                            label: sampleLabel.isEmpty ? "QA Sample" : sampleLabel,
                            streetAddress: sampleStreet,
                            postalCode: samplePostal,
                            zone: sampleZone
                        )
                        appState.simulation.previewAddress = candidate
                        appState.applyPreviewAddressToSaved()
                    } label: {
                        Text("Apply to Saved")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            } header: {
                Text("Address & ZoneResolver Tester")
            }

            Section("Theme & Appearance Matrix") {
                Picker("Appearance", selection: Binding(
                    get: { appState.appearanceMode },
                    set: { mode in
                        appState.simulation.isEnabled = true
                        appState.simulation.appearanceOverride = mode
                    }
                )) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(AppTheme.allCases) { option in
                        Button {
                            appState.simulation.isEnabled = true
                            appState.simulation.themeOverride = option
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 4) {
                                    Circle().fill(option.heroGradientStart).frame(width: 12, height: 12)
                                    Circle().fill(option.accentColor).frame(width: 12, height: 12)
                                    Circle().fill(option.badgeColor).frame(width: 12, height: 12)
                                    Spacer()
                                    if option == theme {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(option.accentColor)
                                    }
                                }
                                Text(option.displayName)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                            .padding(10)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(option == theme ? option.accentColor : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Widget Preview") {
                VStack(spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        compactSmallWidget(address: address, theme: theme, nextTue: nextTue)
                        Spacer(minLength: 0)
                    }
                    compactMediumWidget(address: address, theme: theme, nextTue: nextTue, followingTue: followingTue, organics: organics)
                }
                .padding(.vertical, 4)

                Button {
                    appState.pushSimulationToWidget()
                } label: {
                    Label("Preview in Widget (App Group)", systemImage: "square.grid.2x2.fill")
                }
            }

            Section {
                Button(role: .destructive) {
                    appState.resetSimulationAndLiveWidget()
                } label: {
                    Label("Reset to Real Clock & Live Data", systemImage: "arrow.counterclockwise")
                }
            }
        }
        .navigationTitle("Developer / QA Lab")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func quickJumpButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.caption.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .buttonStyle(.plain)
    }

    private func compactSmallWidget(address: SavedAddress, theme: AppTheme, nextTue: PickupEvent) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(address.label.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                Spacer()
                Text("Z\(address.zone)")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(theme.badgeColor, in: Capsule())
            }
            Spacer()
            HStack(spacing: 6) {
                BinIconCircle(binType: nextTue.binType, theme: theme, size: 28)
                Text(nextTue.binType.shortTitle)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            Text(appState.scheduleEngine.countdownText(to: nextTue.date, from: appState.effectiveDate))
                .font(.caption2.weight(.bold))
                .foregroundStyle(theme.badgeColor)
        }
        .padding(12)
        .frame(width: 148, height: 148)
        .background(
            LinearGradient(colors: [theme.heroGradientStart, theme.heroGradientEnd], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    private func compactMediumWidget(
        address: SavedAddress,
        theme: AppTheme,
        nextTue: PickupEvent,
        followingTue: PickupEvent,
        organics: PickupEvent
    ) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(address.label.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                    Text("Zone \(address.zone)")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(theme.badgeColor, in: Capsule())
                }
                Spacer()
                HStack(spacing: 8) {
                    BinIconCircle(binType: nextTue.binType, theme: theme, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(nextTue.binType.shortTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                        Text(appState.scheduleEngine.countdownText(to: nextTue.date, from: appState.effectiveDate))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(theme.badgeColor)
                    }
                }
                Text(appState.scheduleEngine.formattedDate(nextTue.date, style: .short))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(.white.opacity(0.2))

            VStack(alignment: .leading, spacing: 6) {
                Text("FOLLOWING TUE")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white.opacity(0.65))
                Text(followingTue.binType.shortTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                Text("THU ORGANICS")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white.opacity(0.65))
                Text(appState.scheduleEngine.formattedDate(organics.date, style: .short))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .frame(width: 96, alignment: .leading)
        }
        .padding(12)
        .frame(height: 126)
        .background(
            LinearGradient(colors: [theme.heroGradientStart, theme.heroGradientEnd], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }
}
