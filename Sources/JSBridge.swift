// JSBridge.swift
// Injects the shared JS helper and routes HUD JS messages back to Swift.

import Foundation
import WebKit

final class JSBridge: NSObject, WKScriptMessageHandler {

    private let log: Logger
    private let jsLog: Logger
    private let commandRunner = CommandRunner()
    private weak var owner: HUD?

    init(name: String, controller: WKUserContentController) {
        self.log = Logger(context: "HUD/\(name)/JSBridge")
        self.jsLog = Logger(context: "HUD/\(name)/JS")
        super.init()
        controller.add(self, name: "OuterSpace")
    }

    func setOwner(_ owner: HUD) {
        self.owner = owner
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
        case "log":
            handleLog(method: method, args: args)
        case "hud":
            handleHUDEvent(method: method)
        case "cmd":
            handleCommand(method: method, args: args)
        default:
            log.warn("Unknown HUD JS service: \(service)")
        }
    }

    private func handleHUDEvent(method: String) {
        switch method {
        case "ready":
            owner?.ready()
        case "show":
            owner?.show()
        case "hide":
            owner?.hide()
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

    private func handleCommand(method: String, args: [String: Any]) {
        guard
            let command = args["command"] as? String,
            let requestId = args["requestId"] as? Int
        else {
            log.warn("cmd request missing command or requestId: \(args)")
            return
        }

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let result = try self.commandRunner.run(command)
                switch method {
                case "run":
                    self.sendCommandMessage([
                        "service": "cmd",
                        "method": "runResult",
                        "requestId": requestId,
                        "command": command,
                        "output": result.output
                    ])
                case "json":
                    self.deliverJSONResult(command: command, output: result.output, requestId: requestId)
                default:
                    self.sendCommandError(command: command, requestId: requestId, message: "Unknown cmd method \(method)")
                }
            } catch {
                self.sendCommandError(command: command, requestId: requestId, message: error.localizedDescription)
            }
        }
    }

    private func deliverJSONResult(command: String, output: String, requestId: Int) {
        guard let data = output.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data, options: [])
        else {
            sendCommandError(command: command, requestId: requestId, message: "Command did not return valid JSON")
            return
        }

        sendCommandMessage([
            "service": "cmd",
            "method": "jsonResult",
            "requestId": requestId,
            "command": command,
            "value": object
        ])
    }

    private func sendCommandError(command: String, requestId: Int, message: String) {
        sendCommandMessage([
            "service": "cmd",
            "method": "error",
            "requestId": requestId,
            "command": command,
            "error": message
        ])
    }

    private func sendCommandMessage(_ message: [String: Any]) {
        DispatchQueue.main.async {
            self.owner?.send(message)
        }
    }
}
