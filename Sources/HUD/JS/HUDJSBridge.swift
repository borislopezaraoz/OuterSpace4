// HUDJSBridge.swift
// Bridges JavaScript calls from HUD webpages back into Swift.

import Foundation
import WebKit

final class HUDJSBridge: NSObject, WKScriptMessageHandler {
    private static let handlerName = "hudBridge"

    private let root: HUDJSNode
    private lazy var handlers: [String: ([Any]) -> Void] = root.flattened()
    private weak var controller: WKUserContentController?

    init(root: HUDJSNode) {
        self.root = root
    }

    func install(into controller: WKUserContentController) {
        self.controller = controller
        controller.add(self, name: Self.handlerName)
        controller.addUserScript(makeBootstrapScript())
    }

    deinit {
        controller?.removeScriptMessageHandler(forName: Self.handlerName)
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard
            let payload = message.body as? [String: Any],
            let key = payload["key"] as? String,
            let args = payload["args"] as? [Any],
            let handler = handlers[key]
        else {
            return
        }

        handler(args)
    }

    // MARK: - Script bootstrap

    private func makeBootstrapScript() -> WKUserScript {
        let body = buildScript(for: root, currentPath: "window", keyPath: [])
        let script = """
        (function () {
            const handlers = window.webkit && window.webkit.messageHandlers;
            if (!handlers || !handlers.\(Self.handlerName)) {
                return;
            }
        \(body)
        })();
        """

        return WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    private func buildScript(for node: HUDJSNode, currentPath: String, keyPath: [String]) -> String {
        switch node {
        case .handler:
            let key = keyPath.joined(separator: ".")
            return """
                \(currentPath) = (...args) => window.webkit.messageHandlers.\(Self.handlerName).postMessage({
                    key: '\(key)',
                    args
                });
            """
        case .object(let entries):
            return entries.map { name, child in
                let path = "\(currentPath).\(name)"
                var lines = "\(path) = \(path) || {};\n"
                lines += buildScript(for: child, currentPath: path, keyPath: keyPath + [name])
                return lines
            }.joined(separator: "\n")
        }
    }
}
