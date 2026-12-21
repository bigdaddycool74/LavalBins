import SwiftUI

struct SimulationModeBanner: View {
    let dateText: String?
    let onReset: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "flask.fill")
                .foregroundStyle(.purple)
                .font(.subheadline.weight(.bold))

            VStack(alignment: .leading, spacing: 2) {
                Text("Simulation Mode Active")
                    .font(.caption.weight(.bold))
                Text(dateText ?? "Previewing overrides without mutating saved data.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            Button("Reset") {
                onReset()
            }
            .font(.caption.weight(.semibold))
            .buttonStyle(.bordered)
            .tint(.purple)
        }
        .padding(12)
        .background(Color.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.purple.opacity(0.35), lineWidth: 1)
        )
    }
}
