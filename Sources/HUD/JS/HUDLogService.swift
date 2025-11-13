// HUDLogService.swift
// Routes log.* calls from HUD JavaScript to LoggerService.

import Foundation

final class HUDLogService: HUDJSServiceHandler {
    let service = "log"
    private let logger: LoggerService

    init(logger: LoggerService) {
        self.logger = logger
    }

    func handle(method: String, args: [String: Any]) {
        guard let message = args["message"] as? String else {
            logger.warn("HUD JS log missing message for method \(method)")
            return
        }

        let formatted = "[HUD JS] \(message)"
        switch method {
        case "warn":
            logger.warn(formatted)
        case "error":
            logger.error(formatted)
        case "debug":
            logger.debug(formatted)
        default:
            logger.info(formatted)
        }
    }
}
