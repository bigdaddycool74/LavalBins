import SwiftUI

struct AddressEditorView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let existingAddress: SavedAddress?
    let onSave: (SavedAddress, Bool) -> Void

    @State private var label: String
    @State private var streetAddress: String
    @State private var postalCode: String
    @State private var zone: Int
    @State private var makeActive: Bool
    @State private var resolutionNote: String?

    init(address: SavedAddress?, onSave: @escaping (SavedAddress, Bool) -> Void) {
        self.existingAddress = address
        self.onSave = onSave
        _label = State(initialValue: address?.label ?? "")
        _streetAddress = State(initialValue: address?.streetAddress ?? "")
        _postalCode = State(initialValue: address?.postalCode ?? "")
        _zone = State(initialValue: address?.zone ?? AppConstants.defaultZone)
        _makeActive = State(initialValue: address == nil)
    }

    var body: some View {
        Form {
            Section("Address Details") {
                TextField("Label (e.g., Home, Duplex, Parents)", text: $label)
                TextField("Street address", text: $streetAddress)
                TextField("Postal code (e.g., H7V 1X2)", text: $postalCode)
                    .textInputAutocapitalization(.characters)
            }

            Section {
                Stepper(value: $zone, in: 1...99) {
                    HStack {
                        Text("Collection Zone")
                        Spacer()
                        Text("Zone \(zone)")
                            .fontWeight(.semibold)
                            .foregroundStyle(appState.activeTheme.accentColor)
                    }
                }

                Button {
                    let result = appState.resolveZone(
                        streetAddress: streetAddress,
                        postalCode: postalCode
                    )
                    zone = result.zone
                    resolutionNote = result.note
                } label: {
                    Label("Auto-Detect Zone (Offline Fallback: 13)", systemImage: "location.magnifyingglass")
                }

                if let resolutionNote {
                    Text(resolutionNote)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Zone Assignment")
            }

            if existingAddress == nil {
                Section {
                    Toggle("Set as Active Address", isOn: $makeActive)
                }
            }
        }
        .navigationTitle(existingAddress == nil ? "Add Address" : "Edit Address")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedStreet = streetAddress.trimmingCharacters(in: .whitespacesAndNewlines)
                    let saved = SavedAddress(
                        id: existingAddress?.id ?? UUID(),
                        label: trimmedLabel.isEmpty ? "Address" : trimmedLabel,
                        streetAddress: trimmedStreet.isEmpty ? "Laval, QC" : trimmedStreet,
                        postalCode: postalCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
                        zone: zone,
                        zoneAutoDetected: resolutionNote != nil,
                        lastVerifiedAt: existingAddress?.lastVerifiedAt,
                        verificationStatus: existingAddress?.verificationStatus ?? .neverChecked
                    )
                    onSave(saved, makeActive)
                    dismiss()
                }
                .disabled(streetAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }
}
