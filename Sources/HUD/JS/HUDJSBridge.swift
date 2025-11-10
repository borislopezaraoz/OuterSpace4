// HUDJSBridge.swift
// Bridges JavaScript calls from HUD webpages back into Swift.

import Foundation
import WebKit

final class HUDJSBridge: NSObject, WKScriptMessageHandler {
    private static let handlerName = "hudBridge"

    private let api: HUDJSAPI
    private weak var controller: WKUserContentController?

    init(api: HUDJSAPI) {
        self.api = api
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
            let handler = api[key]
        else {
            return
        }

        handler.invoke(args)
    }

    // MARK: - Script bootstrap

    private func makeBootstrapScript() -> WKUserScript {
        let namespaceMap = buildNamespaceMap()
        let scriptBody = namespaceMap.map { namespace, functions in
            let assignments = functions.map { function in
                """
                    \(function): (...args) => window.webkit.messageHandlers.\(Self.handlerName).postMessage({
                        key: '\(namespace).\(function)',
                        args
                    })
                """
            }.joined(separator: ",\n")

            return """
                window.\(namespace) = window.\(namespace) || {};
                Object.assign(window.\(namespace), {
                \(assignments)
                });
            """
        }.joined(separator: "\n")

        let script = """
        (function () {
            const handlers = window.webkit && window.webkit.messageHandlers;
            if (!handlers || !handlers.\(Self.handlerName)) {
                return;
            }
        \(scriptBody)
        })();
        """

        return WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    private func buildNamespaceMap() -> [String: [String]] {
        var map: [String: [String]] = [:]
        for key in api.keys {
            let parts = key.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            map[parts[0], default: []].append(parts[1])
        }
        return map
    }
}
