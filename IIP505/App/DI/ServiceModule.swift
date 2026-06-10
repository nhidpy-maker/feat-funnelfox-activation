//
//  ServiceModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit
import AperoServiceKitSwift


extension Container {
    var tokenStore: Factory<TokenStore> {
        self { TokenStore() }.singleton
    }
    
    var apeClient: Factory<ApeClient> {
        self { SDKContainer.makeClient(tokenStore: self.tokenStore()) }.singleton
    }

    var finalizeConfigStore: Factory<any FinalizeConfigStore> {
        self { RemoteFinalizeConfigStore() }
    }

    var featureFlags: Factory<any FeatureFlagProviding> {
        self { FirebaseFeatureFlagProvider() }.singleton
    }
}
