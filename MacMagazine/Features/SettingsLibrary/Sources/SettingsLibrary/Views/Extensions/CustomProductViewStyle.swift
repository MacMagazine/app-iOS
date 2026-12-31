import MacMagazineLibrary
import StoreKit
import SwiftUI

// .tint(theme.button.primary.color ?? .blue)

struct CustomProductViewStyle: ProductViewStyle {
    let theme: ThemeColor
    let action: () -> Void

    func makeBody(configuration: Configuration) -> some View {
        switch configuration.state {
        case let .success(product):
            content(
                title: product.displayName,
                description: product.description,
                price: product.displayPrice,
                duration: product.subscription.map {
                    SubscriptionPeriodText.describe(value: $0.subscriptionPeriod.value, unit: $0.subscriptionPeriod.unit)
                },
                action: action
            )

        case .loading:
            content(
                title: "Remover Propagandas",
                description: "Assinatura mensal",
                price: "R$ 59,99",
                duration: "",
                action: nil
            ).redacted(reason: .placeholder)

        case let .failure(error):
            SubscriptionErrorText(message: error.localizedDescription)

        case .unavailable:
            unavailable

        @unknown default:
            unavailable
        }
    }
}

extension CustomProductViewStyle {
    private var unavailable: some View {
        SubscriptionErrorText(message: "Assinatura não disponível")
    }

    @ViewBuilder
    private func content(
        title: String,
        description: String,
        price: String,
        duration: String?,
        action: (() -> Void)?
    ) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(description)
            }
            Spacer()
            Text(price)
                .font(.caption.weight(.bold))
                .foregroundStyle(theme.button.primary.color ?? .blue)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(theme.button.terciary.color ?? .gray, in: .rect(cornerRadius: 30))
                .onTapGesture { action?() }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Assine \(duration != nil ? "por \(duration ?? "")" : "") para remover propagandas por \(price)")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action?() }
    }
}
