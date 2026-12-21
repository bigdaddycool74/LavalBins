import SwiftUI

struct VerificationBannerView: View {
    let status: VerificationStatus
    let zone: Int
    let onVerifyInApp: () -> Void
    let onDismiss: () -> Void

    private var isWarning: Bool {
        status.needsWarningBanner
    }

    private var tintColor: Color {
        isWarning ? .orange : .accentColor
    }

    private var iconName: String {
        isWarning ? "exclamationmark.triangle.fill" : "info.circle.fill"
    }

    private var titleText: String {
        switch status {
        case .unverifiedDynamic:
            return "Local Zone \(zone) schedule active • Dynamic lookup"
        case .failed:
            return "Verification Failed"
        case .confirmed:
            return "Confirmed with laval.ca"
        case .neverChecked:
            return "Local Zone \(zone) schedule active"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iconName)
                .foregroundStyle(tintColor)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                Text(titleText)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let detail = status.detailMessage {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button("Verify on laval.ca") {
                    onVerifyInApp()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(tintColor)
                .padding(.top, 2)
            }

            Spacer(minLength: 4)

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss verification banner")
        }
        .padding(14)
        .background(tintColor.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tintColor.opacity(0.32), lineWidth: 1)
        )
    }
}
