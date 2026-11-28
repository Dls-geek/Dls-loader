//
//  UpdateKnownSourcesOperation.swift
//  AltStore
//
//  Created by Riley Testut on 4/13/22.
//  Copyright © 2022 Riley Testut. All rights reserved.
//

import Foundation

private extension URL
{
   static let sources = AppConstants.Sources.defaultSourcesURL
}

extension UpdateKnownSourcesOperation
{
    private struct Response: Decodable
    {
        var version: Int
        
        var defaultSources: [KnownSource]?
        var blocked: [KnownSource]?

        private enum CodingKeys: String, CodingKey {
            case version
            case defaultSources = "default"
            case blocked
        }
    }
}

class UpdateKnownSourcesOperation: OperationLogging
{
    private let session: URLSession
    
    init()
    {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = AppConstants.Sources.fetchTimeout
        
        if UserDefaults.standard.responseCachingDisabled
        {
            configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
            configuration.urlCache = nil
        }
        
        self.session = URLSession(configuration: configuration)
    }
    
    func execute() async throws -> ([KnownSource], [KnownSource])
    {
        let startTime = CFAbsoluteTimeGetCurrent()
        debugLog("[UpdateKnownSourcesOperation] execute() started")
        defer {
            let elapsed = CFAbsoluteTimeGetCurrent() - startTime
            debugLog("[UpdateKnownSourcesOperation] execute() took: \(String(format: "%.3fs", elapsed))")
        }
        let sources: ([KnownSource], [KnownSource]) = ([], [])
        UserDefaults.standard.recommendedSources = []
        UserDefaults.standard.blockedSources = []
        UserDefaults.standard.defaultSourceIDs = []
        return sources
    }
}
