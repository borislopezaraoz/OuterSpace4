// Bridge.swift
// Routes messages between HUD JS and Swift: JS events (log, hud, cmd) and Swift->JS payloads.

import Foundation
import WebKit

final class Bridge: NSObject, WKScriptMessageHandler {
    private let log: Logger
    private let jsLog: Logger
    private let commandRunner = CommandRunner()
    private weak var webView: WKWebView?
    private weak var hud: HUD?

    init(name: String, webView: WKWebView) {
        self.log = Logger(context: "HUD/\(name)/Bridge")
        self.jsLog = Logger(context: "HUD/\(name)/JS")
        self.webView = webView
        super.init()
        // Register self as handler for window.webkit.messageHandlers.OuterSpace
        webView.configuration.userContentController.add(self, name: "OuterSpace")
    }

    /// Assigns the HUD instance to relay hud events back to Swift.
    func setOwner(_ hud: HUD) {
        self.hud = hud
    }

    /// Swift -> JS: send messages to the HUD page.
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

    /// JS -> Swift: handle messages arriving from the HUD page.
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
        case "hud": handleHUD(method: method)
        case "cmd": handleCommand(method: method, args: args)
        default: log.warn("Unknown HUD JS service: \(service)")
        }
    }

    private func handleHUD(method: String) {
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

    /// Executes shell commands on JS request (cmd.run/json).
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

    /// Runs the command and sends the appropriate response payload.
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

    /// Serializes JSON output before sending it back to JS.
    private func sendJSONResponse(requestId: Int, value: String) {
        guard let json = Utils.parseJSON(value) else {
            sendError(requestId: requestId, message: "Command did not return valid JSON")
            return
        }
        sendResponse(requestId: requestId, response: json)
    }

    /// Posts a successful command response back to JS.
    private func sendResponse(requestId: Int, response: Any) {
        send([
            "requestId": requestId,
            "isResponse": true,
            "isError": false,
            "response": response
        ])
    }

    /// Posts a failed command response back to JS.
    private func sendError(requestId: Int, message: String) {
        send([
            "requestId": requestId,
            "isResponse": true,
            "isError": true,
            "error": message
        ])
    }

}
