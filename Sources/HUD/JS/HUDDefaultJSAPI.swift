// HUDDefaultJSAPI.swift
// Provides the built-in JavaScript API exposed to HUD webpages.

import Foundation

enum HUDDefaultJSAPI {
    static func make(logger: LoggerService) -> HUDJSAPI {
        let providers: [HUDJSAPIProvider] = [
            HUDLogAPIProvider(logger: logger)
        ]

        return providers.reduce(into: [:]) { result, provider in
            result.merge(provider.makeMappings(), uniquingKeysWith: { _, new in new })
        }
    }
}
