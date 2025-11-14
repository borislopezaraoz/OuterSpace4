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
        let payload = args["message"] ?? NSNull()
        let record: [String: Any] = ["HUD JS": payload]
        switch method {
        case "warn":
            logger.warn(record)
        case "error":
            logger.error(record)
        case "debug":
            logger.debug(record)
        default:
            logger.info(record)
        }
    }
}
