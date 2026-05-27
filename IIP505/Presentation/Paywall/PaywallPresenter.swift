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

    private let targetOfferingId = "201_12.99_4.99"

    private func load() async {
        print("[Paywall] load — start, placement=\(placement.identifier), targetOfferingId=\(targetOfferingId)")
        do {
            print("[Paywall] load — fetching offerings…")
            let offerings = try await Purchases.shared.offerings()
            print("[Paywall] load — offerings fetched, count=\(offerings.all.count), keys=[\(offerings.all.keys.joined(separator: ", "))]")
            print("[Paywall] load — current=\(offerings.current?.identifier ?? "nil")")

            if let offering = offerings.all[targetOfferingId] {
                print("[Paywall] load — found offering=\(offering.identifier), packages=\(offering.availablePackages.count)")
                offering.availablePackages.forEach {
                    print("[Paywall] load — package: \($0.identifier), product=\($0.storeProduct.productIdentifier), price=\($0.localizedPriceString)")
                }
                state = .loaded(offering)
                print("[Paywall] load — state → .loaded")
            } else {
                print("[Paywall] load — offering \(targetOfferingId) NOT found → falling back to DefaultPaywallView")
                fallbackOfferingId = targetOfferingId
                state = .failed
            }
        } catch {
            print("[Paywall] load — error fetching offerings: \(error)")
            fallbackOfferingId = targetOfferingId
            state = .failed
            print("[Paywall] load — state → .failed (error)")
        }
    }

    private func loadFallbackPlans() async -> ([PaywallPlan], String) {
        do {
            let offerings = try await Purchases.shared.offerings()
            guard let offering = offerings.all[targetOfferingId] else { return ([], targetOfferingId) }
            let plans = offering.availablePackages.map {
                PaywallPlan(
                    id: $0.storeProduct.productIdentifier,
                    title: $0.storeProduct.localizedTitle,
                    price: $0.localizedPriceString
                )
            }
            return (plans, targetOfferingId)
        } catch {
            print("[Paywall] loadFallbackPlans — error: \(error)")
            return ([], targetOfferingId)
        }
    }

    private enum LoadState {
        case loading
        case loaded(Offering)
        case empty
        case failed
    }
}
