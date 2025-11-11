// HUDLogAPIProvider.swift
// Exposes log.* helpers to HUD JavaScript.

import Foundation

struct HUDLogAPIProvider: HUDJSAPIProvider {
    let logger: LoggerService

    func makeMappings() -> HUDJSAPI {
        [
            "log.info": HUDJSFunction.firstString { logger.info("[HUD JS] \($0)") },
            "log.warn": HUDJSFunction.firstString { logger.warn("[HUD JS] \($0)") },
            "log.error": HUDJSFunction.firstString { logger.error("[HUD JS] \($0)") },
            "log.debug": HUDJSFunction.firstString { logger.debug("[HUD JS] \($0)") }
        ]
    }
}
