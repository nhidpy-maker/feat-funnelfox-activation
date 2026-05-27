import SwiftUI
import Combine

// MARK: - Display model (no RC dependency)

struct PaywallPlan: Identifiable {
    let id: String
    let title: String
    let price: String
}

// MARK: - View

/// Default fallback paywall. Data-driven: caller loads plans and wires purchase/restore.
/// TODO quangdv: Replace placeholder UI with app design (hero image, feature list, colours).
struct DefaultPaywallView: View {

    let plans: [PaywallPlan]
    let onPurchase: (_ planId: String) async -> Void
    let onRestore: () async -> Void
    let onDismiss: () -> Void

    @State private var selectedPlan: PaywallPlan?
    @State private var isPurchasing = false
    @State private var isRestoring = false

    init(
        plans: [PaywallPlan],
        onPurchase: @escaping (_ planId: String) async -> Void,
        onRestore: @escaping () async -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.plans = plans
        self.onPurchase = onPurchase
        self.onRestore = onRestore
        self.onDismiss = onDismiss
        _selectedPlan = State(initialValue: plans.first)
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding([.top, .horizontal])

            Spacer()

            // TODO: Replace with app hero image + feature list
            VStack(spacing: 8) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.yellow)
                Text("Go Premium")
                    .font(.title.bold())
                Text("Unlock all features")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if plans.isEmpty {
                Text("No plans available")
                    .foregroundStyle(.secondary)
                    .frame(height: 120)
            } else {
                VStack(spacing: 10) {
                    ForEach(plans) { plan in
                        PlanRow(
                            plan: plan,
                            isSelected: selectedPlan?.id == plan.id
                        ) { selectedPlan = plan }
                    }
                }
                .padding(.horizontal)
            }

            Button {
                guard let plan = selectedPlan else { return }
                Task { await purchase(plan) }
            } label: {
                ZStack {
                    if isPurchasing {
                        ProgressView().tint(.white)
                    } else {
                        Text("Continue").fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(selectedPlan == nil ? Color.gray.opacity(0.4) : Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(selectedPlan == nil || isPurchasing || isRestoring)
            .padding(.horizontal)

            Button {
                Task { await restore() }
            } label: {
                if isRestoring {
                    ProgressView().scaleEffect(0.7).frame(height: 20)
                } else {
                    Text("Restore Purchases")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .disabled(isPurchasing || isRestoring)
            .padding(.bottom)
        }
    }

    // MARK: - Private

    private func purchase(_ plan: PaywallPlan) async {
        isPurchasing = true
        await onPurchase(plan.id)
        isPurchasing = false
        onDismiss()
    }

    private func restore() async {
        isRestoring = true
        await onRestore()
        isRestoring = false
        onDismiss()
    }
}

// MARK: - Plan row

private struct PlanRow: View {
    let plan: PaywallPlan
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    // TODO: Replace with localized plan labels
                    Text(plan.title)
                        .font(.subheadline.weight(.medium))
                    Text(plan.price)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected ? Color.accentColor : Color.secondary.opacity(0.25),
                        lineWidth: 1.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

private let mockPlans = [
    PaywallPlan(id: "weekly",  title: "Weekly",  price: "$7.99 / week"),
    PaywallPlan(id: "monthly", title: "Monthly", price: "$14.99 / month"),
    PaywallPlan(id: "annual",  title: "Annual",  price: "$39.99 / year"),
]

#Preview("With plans") {
    DefaultPaywallView(
        plans: mockPlans,
        onPurchase: { _ in },
        onRestore: {},
        onDismiss: {}
    )
}

#Preview("Empty plans") {
    DefaultPaywallView(
        plans: [],
        onPurchase: { _ in },
        onRestore: {},
        onDismiss: {}
    )
}

#Preview("As sheet") {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            DefaultPaywallView(
                plans: mockPlans,
                onPurchase: { _ in },
                onRestore: {},
                onDismiss: {}
            )
            .presentationDetents([.large])
        }
}
