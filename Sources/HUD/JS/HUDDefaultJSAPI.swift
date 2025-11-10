// HUDDefaultJSAPI.swift
// Provides the built-in JavaScript API exposed to HUD webpages.

import Foundation

enum HUDDefaultJSAPI {
    static func make(logger: LoggerService) -> HUDJSAPI {
        [
            "log.info": HUDJSFunction.firstString { logger.info("[HUD JS] \($0)") },
            "log.warn": HUDJSFunction.firstString { logger.warn("[HUD JS] \($0)") },
            "log.error": HUDJSFunction.firstString { logger.error("[HUD JS] \($0)") },
            "log.debug": HUDJSFunction.firstString { logger.debug("[HUD JS] \($0)") }
        ]
    }
}
