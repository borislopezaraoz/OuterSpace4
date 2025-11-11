// HUDDefaultJSAPI.swift
// Provides the built-in JavaScript API exposed to HUD webpages.

import Foundation

enum HUDDefaultJSAPI {
    static func make(logger: LoggerService) -> HUDJSNode {
        let logEntries: [String: HUDJSNode] = [
            "info": HUDJSNode.string { logger.info("[HUD JS] \($0)") },
            "warn": HUDJSNode.string { logger.warn("[HUD JS] \($0)") },
            "error": HUDJSNode.string { logger.error("[HUD JS] \($0)") },
            "debug": HUDJSNode.string { logger.debug("[HUD JS] \($0)") }
        ]

        let root: [String: HUDJSNode] = [
            "log": .object(logEntries)
        ]

        return .object(root)
    }
}
