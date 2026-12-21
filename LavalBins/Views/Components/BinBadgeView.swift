import SwiftUI

struct ZoneBadgeView: View {
    let zone: Int
    let theme: AppTheme
    var compact: Bool = false

    var body: some View {
        Text(compact ? "\(zone)" : "Zone \(zone)")
            .font(compact ? .caption2.weight(.bold) : .caption.weight(.bold))
            .foregroundStyle(Color(red: 0.08, green: 0.12, blue: 0.18))
            .padding(.horizontal, compact ? 7 : 10)
            .padding(.vertical, compact ? 3 : 5)
            .background(theme.badgeColor, in: Capsule())
            .accessibilityLabel("Zone \(zone)")
    }
}

struct BinIconCircle: View {
    let binType: BinType
    let theme: AppTheme
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle()
                .fill(theme.cardTint(for: binType))
            Image(systemName: binType.sfSymbolName)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
