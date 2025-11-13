// HUDLoggerJSAdapter.swift
// Exposes log.* functions to HUD JavaScript so pages can emit Swift logs.

import Foundation
import WebKit

final class HUDLoggerJSAdapter: NSObject, HUDJSAdapter {
    private let logger: LoggerService
    private weak var controller: WKUserContentController?
    private static let handlerName = "log"

    init(logger: LoggerService) {
        self.logger = logger
    }

    func install(on controller: WKUserContentController) {
        self.controller = controller
        controller.add(self, name: Self.handlerName)
    }

    deinit {
        controller?.removeScriptMessageHandler(forName: Self.handlerName)
    }
}

extension HUDLoggerJSAdapter: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard
            let payload = message.body as? [String: Any],
            let level = payload["level"] as? String,
            let text = payload["message"] as? String
        else {
            return
        }

        let formatted = "[HUD JS] \(text)"
        switch level {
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
