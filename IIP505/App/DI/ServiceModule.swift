//
//  ServiceModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit

@MainActor
extension Container {
    var apiClient: Factory<any APIClientProtocol> {
        self { APIClient(baseURL: URL(string: "https://dummyjson.com")!) }.singleton
    }

}
