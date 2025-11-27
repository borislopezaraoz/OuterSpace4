// JSBridge.swift
// Injects the shared JS helper and routes HUD JS messages back to Swift.

import Foundation
import WebKit

final class JSBridge: NSObject, WKScriptMessageHandler {
    private let log: Logger
    private let jsLog: Logger
    private let commandRunner = CommandRunner()
    private weak var webView: WKWebView?
    private weak var hud: HUD?

    init(name: String, webView: WKWebView) {
        self.log = Logger(context: "HUD/\(name)/JSBridge")
        self.jsLog = Logger(context: "HUD/\(name)/JS")
        self.webView = webView
        super.init()
        webView.configuration.userContentController.add(self, name: "OuterSpace")
    }

    func setOwner(_ hud: HUD) {
        self.hud = hud
    }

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
        switch service {
        case "log": handleLog(method: method, args: args)
        case "hud": handleHUDEvent(method: method)
        case "cmd": handleCommand(method: method, args: args)
        default: log.warn("Unknown HUD JS service: \(service)")
        }
    }

    private func handleHUDEvent(method: String) {
        switch method {
        case "ready": hud?.markReady()
        case "show": hud?.show()
        case "hide": hud?.hide()
        case "exit": hud?.exit()
        default: log.warn("Unknown HUD JS method: \(method)")
        }
    }

    private func handleLog(method: String, args: [String: Any]) {
        let message = args["message"] ?? NSNull()
        switch method {
        case "warn": jsLog.warn(message)
        case "error": jsLog.error(message)
        case "debug": jsLog.debug(message)
        default: jsLog.info(message)
        }
    }

    private func handleCommand(method: String, args: [String: Any]) {
        guard
            let command = args["command"] as? String,
            let requestId = args["requestId"] as? Int
        else {
            log.warn("cmd request missing command or requestId: \(args)")
            return
        }

        DispatchQueue.global(qos: .userInitiated).async {
            self.executeCommand(method: method, command: command, requestId: requestId)
        }
    }

    private func executeCommand(method: String, command: String, requestId: Int) {
        do {
            let output = try commandRunner.run(command).output
            switch method {
            case "run": sendResponse(requestId: requestId, response: output)
            case "json": sendJSONResponse(requestId: requestId, value: output)
            default: sendError(requestId: requestId, message: "Unsupported cmd \(method)")
            }
        } catch {
            sendError(requestId: requestId, message: error.localizedDescription)
        }
    }

    private func sendJSONResponse(requestId: Int, value: String) {
        guard let json = parseJSON(value) else {
            sendError(requestId: requestId, message: "Command did not return valid JSON")
            return
        }
        sendResponse(requestId: requestId, response: json)
    }

    private func sendResponse(requestId: Int, response: Any) {
        send([
            "requestId": requestId,
            "isResponse": true,
            "isError": false,
            "response": response
        ])
    }

    private func sendError(requestId: Int, message: String) {
        send([
            "requestId": requestId,
            "isResponse": true,
            "isError": true,
            "error": message
        ])
    }

    @MainActor
    func send(_ payload: [String: Any]) {
        guard let webView else { return }
        webView.callAsyncJavaScript(
            "window.safelyHandleOuterSpaceMessage(message)",
            arguments: ["message": payload],
            in: nil,
            in: .page
        )
    }

    private func parseJSON(_ text: String) -> Any? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }
}
