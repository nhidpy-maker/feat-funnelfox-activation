import RevenueCat
import RevenueCatUI
import SwiftUI

struct PaywallPresenter: View {

    let placement: PaywallPlacement
    let onDismiss: () -> Void

    @State private var state: LoadState = .loading
    @State private var fallbackPlans: [PaywallPlan] = []
    @State private var fallbackOfferingId: String = ""

    var body: some View {
        switch state {
        case .loading:
            ProgressView()
                .task { await load() }
        case .loaded(let offering):
            PaywallView(offering: offering)
        case .empty:
            Color.clear.onAppear { onDismiss() }
        case .failed:
            DefaultPaywallView(
                plans: fallbackPlans,
                onPurchase: { planId in
                    await RevenueCatManager.shared.purchase(
                        productID: planId,
                        offeringId: fallbackOfferingId
                    )
                },
                onRestore: {
                    await RevenueCatManager.shared.restore(fallbackPlacement: placement)
                },
                onDismiss: onDismiss
            )
        }
    }

    private func load() async {
        if let offering = await RevenueCatManager.shared.paywallOffering(for: placement) {
            state = .loaded(offering)
        } else {
            let (plans, offeringId) = await loadFallbackPlans()
            fallbackPlans = plans
            fallbackOfferingId = offeringId
            state = .failed
        }
    }

    private func loadFallbackPlans() async -> ([PaywallPlan], String) {
        guard let offerings = try? await Purchases.shared.offerings() else { return ([], "") }
        let offering = offerings.currentOffering(forPlacement: placement.identifier)
            ?? offerings.current
        guard let offering else { return ([], "") }
        let plans = offering.availablePackages.map {
            PaywallPlan(
                id: $0.storeProduct.productIdentifier,
                title: $0.storeProduct.localizedTitle,
                price: $0.localizedPriceString
            )
        }
        return (plans, offering.identifier)
    }

    private enum LoadState {
        case loading
        case loaded(Offering)
        case empty
        case failed
    }
}
