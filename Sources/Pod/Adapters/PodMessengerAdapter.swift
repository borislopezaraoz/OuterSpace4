// PodMessengerAdapter.swift
// Enables pod scripts to send fire-and-forget messages back to their hosting Pod.

import Foundation
import JavaScriptCore

struct PodMessengerAdapter: JavaScriptAdapter {
    private let namespace: NSString = "pod"
    private let bridge: PodMessengerBridge

    init(bridge: PodMessengerBridge) {
        self.bridge = bridge
    }

    func register(in context: JSContext) {
        let api = PodMessengerAPI(bridge: bridge)
        context.setObject(api, forKeyedSubscript: namespace)
    }
}

final class PodMessengerBridge {
    weak var pod: Pod?
}

@objc private protocol PodMessengerAPIExports: JSExport {
    func emit(_ payload: JSValue)
}

private final class PodMessengerAPI: NSObject, PodMessengerAPIExports {
    private let bridge: PodMessengerBridge

    init(bridge: PodMessengerBridge) {
        self.bridge = bridge
    }

    func emit(_ payload: JSValue) {
        guard let dictionary = payload.toDictionary() as? [String: Any] else {
            DispatchQueue.main.async { [bridge] in
                bridge.pod?.logScriptBridgeWarning("pod.emit expected an object payload")
            }
            return
        }

        DispatchQueue.main.async { [bridge] in
            bridge.pod?.receiveScriptMessage(dictionary)
        }
    }
}
