import SwiftUI

struct SpeedChip: View {
    @ScaledMetric(relativeTo: .footnote) private var size: CGFloat = 36

    let label: String
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.05))
                .frame(width: size, height: size)

            Text(label)
                .font(.footnote.weight(.semibold))
                .foregroundColor(isSelected ? .white : Color.primary.opacity(0.9))
        }
    }
}
