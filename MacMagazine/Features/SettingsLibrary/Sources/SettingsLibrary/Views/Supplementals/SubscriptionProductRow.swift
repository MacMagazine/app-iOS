import MacMagazineLibrary
import SwiftUI

struct SubscriptionProductRow: View {
    @Environment(\.theme) private var theme: ThemeColor

    let product: SubscriptionProduct
    let action: () -> Void

    var body: some View {
        HStack {
            Text(product.description)
            Spacer()
            Text(product.price)
                .font(.caption.weight(.bold))
                .foregroundStyle(theme.button.primary.color ?? .blue)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(theme.button.terciary.color ?? .gray, in: .rect(cornerRadius: 30))
                .onTapGesture(perform: action)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
    }

    private var label: String {
        let period = product.period.map { " por \($0)" } ?? ""
        return "Assine\(period) para remover propagandas por \(product.price)"
    }
}
