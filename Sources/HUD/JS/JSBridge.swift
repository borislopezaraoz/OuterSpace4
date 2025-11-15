// JSBridge.swift
// Central bridge that routes HUD JavaScript calls into Swift services.

import Foundation
import WebKit

final class JSBridge: NSObject, WKScriptMessageHandler {
    private static let handlerName = "OuterSpace"

    private weak var controller: WKUserContentController?
    private let logger: LoggerService
    private let jsLogger: LoggerService

    init(hudName: String, controller: WKUserContentController) {
        let bridgeLogger = LoggerService(context: "HUD/\(hudName)/JSBridge")
        self.logger = bridgeLogger
        self.jsLogger = LoggerService(context: "HUD/\(hudName)/JS")
        self.controller = controller
        super.init()
        controller.add(self, name: Self.handlerName)
        controller.addUserScript(Self.makeOuterSpaceScript())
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

        switch serviceName {
        case "log":
            handleLog(method: method, args: args)
        default:
            logger.warn("Unknown HUD JS service: \(serviceName)")
        }
    }

    private static func makeOuterSpaceScript() -> WKUserScript {
        let env = ProcessInfo.processInfo.environment
        guard let path = env["HUD_OUTERSPACE_JS"] else {
            fatalError("HUD_OUTERSPACE_JS is not set; cannot inject OuterSpace.js")
        }

        let url = URL(fileURLWithPath: path)
        let source: String
        do {
            source = try String(contentsOf: url, encoding: .utf8)
        } catch {
            fatalError("Failed to read HUD_OUTERSPACE_JS at \(path): \(error)")
        }

        return WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }

    private func handleLog(method: String, args: [String: Any]) {
        let message = args["message"] ?? NSNull()
        switch method {
        case "warn":
            jsLogger.warn(message)
        case "error":
            jsLogger.error(message)
        case "debug":
            jsLogger.debug(message)
        default:
            jsLogger.info(message)
        }
    }
}
