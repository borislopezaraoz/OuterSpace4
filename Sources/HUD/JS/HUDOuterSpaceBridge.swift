// HUDOuterSpaceBridge.swift
// Central bridge that routes HUD JavaScript calls into Swift services.

import Foundation
import WebKit

protocol HUDJSServiceHandler: AnyObject {
    var service: String { get }
    func handle(method: String, args: [String: Any])
}

final class HUDOuterSpaceBridge: NSObject, WKScriptMessageHandler {
    private static let handlerName = "OuterSpace"

    private weak var controller: WKUserContentController?
    private let handlers: [String: HUDJSServiceHandler]
    private let logger: LoggerService

    init(logger: LoggerService, services: [HUDJSServiceHandler]) {
        var map: [String: HUDJSServiceHandler] = [:]
        services.forEach { map[$0.service] = $0 }
        self.handlers = map
        self.logger = logger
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
            let service = payload["service"] as? String,
            let method = payload["method"] as? String
        else {
            logger.error("HUD JS payload missing service/method: \(message.body)")
            return
        }

        let args = payload["args"] as? [String: Any] ?? [:]

        guard let handler = handlers[service] else {
            logger.warn("HUD JS unknown service: \(service)")
            return
        }

        handler.handle(method: method, args: args)
    }
}
