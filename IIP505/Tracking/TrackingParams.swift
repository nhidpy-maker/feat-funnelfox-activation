import Foundation

struct TrackingParams: Equatable {
    var utmSource: String?
    var utmCampaign: String?
    var utmCreativeId: String?
    var utmAsset: String?
    var utmKeyword: String?
    var adjT: String?
    var utmEncryptToken: String?
    var referPsid: String?
    var referScenario: String?

    mutating func mergeIfEmpty(_ other: TrackingParams) {
        if utmSource?.isEmpty != false { utmSource = other.utmSource }
        if utmCampaign?.isEmpty != false { utmCampaign = other.utmCampaign }
        if utmCreativeId?.isEmpty != false { utmCreativeId = other.utmCreativeId }
        if utmAsset?.isEmpty != false { utmAsset = other.utmAsset }
        if utmKeyword?.isEmpty != false { utmKeyword = other.utmKeyword }
        if adjT?.isEmpty != false { adjT = other.adjT }
        if utmEncryptToken?.isEmpty != false { utmEncryptToken = other.utmEncryptToken }
        if referPsid?.isEmpty != false { referPsid = other.referPsid }
        if referScenario?.isEmpty != false { referScenario = other.referScenario }
    }

    static func parse(queryItems: [URLQueryItem]) -> TrackingParams {
        func v(_ name: String) -> String? {
            queryItems.first { $0.name == name }?.value
        }
        return TrackingParams(
            utmSource: v("utm_source"),
            utmCampaign: v("utm_campaign") ?? v("adj_campaign"),
            utmCreativeId: v("utm_creative_id"),
            utmAsset: v("utm_asset"),
            utmKeyword: v("utm_keyword"),
            adjT: v("adj_t"),
            utmEncryptToken: v("utm_encrypt_token"),
            referPsid: v("psid"),
            referScenario: v("adj_label")
        )
    }
}
