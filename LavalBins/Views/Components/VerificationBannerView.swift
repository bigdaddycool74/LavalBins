import SwiftUI

struct VerificationBannerView: View {
    let status: VerificationStatus
    let onVerifyOnWeb: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                Text("Verify on laval.ca")
                    .font(.subheadline.weight(.semibold))
                if let detail = status.detailMessage {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button("Open laval.ca/recherche-par-adresse") {
                    onVerifyOnWeb()
                }
                .font(.caption.weight(.semibold))
                .padding(.top, 2)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }
}
