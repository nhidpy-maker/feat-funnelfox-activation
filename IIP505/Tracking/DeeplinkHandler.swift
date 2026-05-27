import Foundation
import AdjustSdk
import Combine

/// Single funnel for all deeplink sources:
/// 1. Custom URL scheme via `application(_:open url:)`
/// 2. Universal Link via `application(_:continue userActivity:)`
/// 3. Adjust deferred deeplink via `AdjustDelegate.adjustDeferredDeeplinkReceived`
/// Plus attribution merge via `AdjustDelegate.adjustAttributionChanged`.
@MainActor
final class DeeplinkHandler: ObservableObject {
    static let shared = DeeplinkHandler()

    @Published private(set) var current: TrackingParams = TrackingParams()

    private var hasLoggedInstall = false

    private init() {}

    // MARK: - Entry points

    @discardableResult
    func handleOpenURL(_ url: URL) -> Bool {
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let items = comps.queryItems else { return false }
        merge(TrackingParams.parse(queryItems: items))
        if let deeplink = ADJDeeplink(deeplink: url) {
            Adjust.processAndResolve(deeplink) { _ in }
        }
        logInstallIfNeeded()
        return true
    }

    @discardableResult
    func handleUniversalLink(_ activity: NSUserActivity) -> Bool {
        guard activity.activityType == NSUserActivityTypeBrowsingWeb,
              let url = activity.webpageURL else { return false }
        return handleOpenURL(url)
    }

    func ingestDeferred(_ url: URL?) {
        guard let url,
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let items = comps.queryItems else { return }
        merge(TrackingParams.parse(queryItems: items))
        logInstallIfNeeded()
    }

    func ingestAttribution(_ attr: ADJAttribution?) {
        guard let attr else { return }
        let network = attr.network ?? ""
        let campaign = attr.campaign ?? ""
        let creative = attr.creative ?? ""
        let adgroup = attr.adgroup ?? ""
        let trackerToken = attr.trackerToken ?? ""

        let p = TrackingParams(
            utmSource: network.isEmpty ? "organic" : network,
            utmCampaign: campaign,
            utmCreativeId: creative,
            utmAsset: adgroup,
            adjT: trackerToken
        )
        merge(p)

        // TODO: quangdv — log app_install_referrer event với các params bên dưới
        // Organic:      utmSource="organic", campaign/creative/adgroup/trackerToken=""
        // Non-organic:  utmSource=network, utmCampaign=campaign, utmCreativeId=creative,
        //               utmAsset=adgroup, adjT=trackerToken, + các field từ current nếu có
        // Lưu ý: nếu campaign != "" thì handleOpenURL đã fire rồi, không log lại ở đây
        print("[ATT] [Log Event] app_install_referrer — source=\(network.isEmpty ? "organic" : network) campaign=\(campaign) creative=\(creative) adgroup=\(adgroup) trackerToken=\(trackerToken)")
    }

    // MARK: - Internal

    private func merge(_ incoming: TrackingParams) {
        var next = current
        next.mergeIfEmpty(incoming)
        current = next
    }

    private func logInstallIfNeeded() {
        guard !hasLoggedInstall else { return }
        guard current.utmCampaign != nil || current.utmSource != nil else { return }
        hasLoggedInstall = true
        // TODO: quangdv — log app_install_referrer event từ custom URL scheme path
        // Params: current.utmSource, utmCampaign, utmCreativeId, utmAsset, adjT, ...
        print("[ATT] [Log Event] app_install_referrer — source=\(current.utmSource ?? "") campaign=\(current.utmCampaign ?? "") creativeId=\(current.utmCreativeId ?? "") asset=\(current.utmAsset ?? "") adjT=\(current.adjT ?? "")")
    }
}
