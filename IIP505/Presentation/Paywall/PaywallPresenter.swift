import RevenueCat
import RevenueCatUI
import SwiftUI

struct PaywallPresenter: View {

    let placement: PaywallPlacement
    /// When set, bypasses placement lookup and loads this offering directly.
    var offeringId: String? = nil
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
            let _ = print("[Paywall] PaywallView — rendering offering=\(offering.identifier), packages=\(offering.availablePackages.count)")
            PaywallView(offering: offering)
                .onAppear { print("[Paywall] PaywallView — appeared") }
                .onDisappear { print("[Paywall] PaywallView — disappeared") }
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
        if RevenueCatManager.shared.isPremium {
            print("[Paywall] load - user subscription, finish !")
            onDismiss()
            return
        }
        print("[Paywall] load — start, placement=\(placement.identifier), offeringId=\(offeringId ?? "nil")")
        let offering: Offering?
        if let offeringId {
            offering = await RevenueCatManager.shared.offering(byId: offeringId)
            print("[Paywall] load — loaded by offeringId=\(offeringId): \(offering?.identifier ?? "nil")")
        } else {
            offering = await RevenueCatManager.shared.paywallOffering(for: placement)
            print("[Paywall] load — loaded by placement=\(placement.identifier): \(offering?.identifier ?? "nil")")
        }
        guard let offering else {
            print("[Paywall] load — no offering → .failed")
            state = .failed
            return
        }
        print("[Paywall] load — offering=\(offering.identifier), packages=\(offering.availablePackages.count)")
        offering.availablePackages.forEach {
            print("[Paywall] load — package: \($0.identifier), product=\($0.storeProduct.productIdentifier), price=\($0.localizedPriceString)")
        }
        fallbackOfferingId = offering.identifier
        state = .loaded(offering)
        print("[Paywall] load — state → .loaded")
    }

    private enum LoadState {
        case loading
        case loaded(Offering)
        case empty
        case failed
    }
}
