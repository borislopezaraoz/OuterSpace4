// JSBridge.swift
// Injects the shared JS helper and routes HUD JS messages back to Swift.

import Foundation
import WebKit

@MainActor
protocol JSBridgeDelegate: AnyObject {
    func jsBridgeDidBecomeReady(_ bridge: JSBridge)
    func jsBridgeRequestsShow(_ bridge: JSBridge)
    func jsBridgeRequestsHide(_ bridge: JSBridge)
}

final class JSBridge: NSObject, WKScriptMessageHandler {
    private static let handlerName = "OuterSpace"

    // MARK: Private state

    private weak var controller: WKUserContentController?
    private let log: LoggerService
    private let jsLog: LoggerService
    weak var delegate: JSBridgeDelegate?

    // MARK: Lifecycle

    init(name: String, controller: WKUserContentController) {
        self.log = LoggerService(context: "HUD/\(name)/JSBridge")
        self.jsLog = LoggerService(context: "HUD/\(name)/JS")
        self.controller = controller
        super.init()

        // Hook WebKit events and inject the shared OuterSpace helper.
        controller.add(self, name: Self.handlerName)
        controller.addUserScript(Self.outerSpaceScript())
    }

    deinit {
        controller?.removeScriptMessageHandler(forName: Self.handlerName)
    }

    // MARK: Message handling

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard
            let payload = message.body as? [String: Any],
            let service = payload["service"] as? String,
            let method = payload["method"] as? String
        else {
            log.warn("Invalid HUD JS payload: \(message.body)")
            return
        }

        let args = payload["args"] as? [String: Any] ?? [:]
        route(service: service, method: method, args: args)
    }

    private func route(service: String, method: String, args: [String: Any]) {
        switch service {
        case "log":
            handleLog(method: method, args: args)
        case "hud":
            handleHUDEvent(method: method)
        default:
            log.warn("Unknown HUD JS service: \(service)")
        }
    }

    private func handleHUDEvent(method: String) {
        switch method {
        case "ready":
            delegate?.jsBridgeDidBecomeReady(self)
        case "show":
            delegate?.jsBridgeRequestsShow(self)
        case "hide":
            delegate?.jsBridgeRequestsHide(self)
        default:
            log.warn("Unknown HUD JS method: \(method)")
        }
    }

    private func handleLog(method: String, args: [String: Any]) {
        let message = args["message"] ?? NSNull()
        switch method {
        case "warn":
            jsLog.warn(message)
        case "error":
            jsLog.error(message)
        case "debug":
            jsLog.debug(message)
        default:
            jsLog.info(message)
        }
    }

    // MARK: Script injection

    private static func outerSpaceScript() -> WKUserScript {
        // In the new model OuterSpace.js is included directly by the page,
        // but keep a noop script in case older pages omit it.
        return WKUserScript(source: "", injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }
}
