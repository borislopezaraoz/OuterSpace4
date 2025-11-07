// PodMessengerAdapter.swift
// Enables pod scripts to send fire-and-forget messages back to their hosting Pod.

import Foundation
import JavaScriptCore

struct PodMessengerAdapter: JavaScriptAdapter {
    private let namespace: NSString = "pod"
    private unowned let pod: Pod

    init(pod: Pod) {
        self.pod = pod
    }

    func register(in context: JSContext) {
        let api = PodMessengerAPI(pod: pod)
        context.setObject(api, forKeyedSubscript: namespace)
    }
}

@objc private protocol PodMessengerAPIExports: JSExport {
    func emit(_ payload: JSValue)
}

private final class PodMessengerAPI: NSObject, PodMessengerAPIExports {
    private unowned let pod: Pod

    init(pod: Pod) {
        self.pod = pod
    }

    func emit(_ payload: JSValue) {
        guard let dictionary = payload.toDictionary() as? [String: Any] else {
            return
        }

        DispatchQueue.main.async { [pod] in
            pod.receiveScriptMessage(dictionary)
        }
    }
}
