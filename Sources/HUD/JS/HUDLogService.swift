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
        let message = args["message"] ?? NSNull()
        switch method {
        case "warn":
            logger.warn(message)
        case "error":
            logger.error(message)
        case "debug":
            logger.debug(message)
        default:
            logger.info(message)
        }
    }
}
