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
        let formatted = "[HUD JS] \(describe(args["message"]))"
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

    private func describe(_ value: Any?) -> String {
        guard let value else { return "null" }

        if let string = value as? String {
            return string
        }

        if JSONSerialization.isValidJSONObject(value) {
            if let data = try? JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted]),
               let text = String(data: data, encoding: .utf8) {
                return text
            }
        }

        if let array = value as? [Any] {
            return array.map { String(describing: $0) }.joined(separator: ", ")
        }

        return String(describing: value)
    }
}
