// HUDJSBridge.swift
// Central bridge that routes HUD JavaScript calls into Swift services.

import Foundation
import WebKit

final class HUDJSBridge: NSObject, WKScriptMessageHandler {
    private static let handlerName = "OuterSpace"

    private weak var controller: WKUserContentController?
    private let logger: LoggerService
    private let services: [String: HUDJSServiceHandler]

    init(hudName: String) {
        let bridgeLogger = LoggerService(context: "HUD/\(hudName)/JSBridge")
        self.logger = bridgeLogger
        let logService = HUDLogService(logger: LoggerService(context: "HUD/\(hudName)/JS"))
        services = [logService.service: logService]
    }

    func install(on controller: WKUserContentController) {
        self.controller = controller
        controller.add(self, name: Self.handlerName)
    }

    deinit {
        controller?.removeScriptMessageHandler(forName: Self.handlerName)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard
            let payload = message.body as? [String: Any],
            let serviceName = payload["service"] as? String,
            let method = payload["method"] as? String
        else {
            logger.warn("Invalid HUD JS payload: \(message.body)")
            return
        }

        let args = payload["args"] as? [String: Any] ?? [:]

        guard let service = services[serviceName] else {
            logger.warn("Unknown HUD JS service: \(serviceName)")
            return
        }

        service.handle(method: method, args: args)
    }
}
