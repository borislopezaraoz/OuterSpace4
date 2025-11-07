// Pod.swift
// Loads a pod script, manages its JavaScript context, and preloads associated HUD overlays.

import Foundation
import AppKit
import JavaScriptCore

/// A Pod loads `pod.js` from a directory and keeps its JavaScript context alive.
@MainActor
public final class Pod: NSObject {
    public let homeURL: URL
    public let name: String
    private let runner: JSRunner
    private let handleFunction: JSValue
    private var huds: [String: HUD] = [:]
    private let logger = LoggerService()

    /// Loads `pod.js` from the given directory and wires up adapters/HUDs.
    public init(homeURL: URL) throws {
        self.homeURL = homeURL
        self.name = homeURL.lastPathComponent

        let scriptURL = homeURL.appendingPathComponent("pod.js")
        guard FileManager.default.fileExists(atPath: scriptURL.path) else {
            throw PodError.missingScript(scriptURL)
        }

        runner = try JSRunner.makeStandardRunner()
        // Running pod.js defines globals (and could later return pod-level config).
        _ = try runner.evaluateScript(at: scriptURL)

        guard let handle = runner.jsContext.objectForKeyedSubscript("handle"),
              handle.isObject else {
            throw PodError.missingHandle
        }

        handleFunction = handle
        super.init()
        discoverHUDs()
    }

    /// Sends a message to the pod and returns the JSON result.
    /// Sends a JSON message into the pod and returns the JSON response if available.
    @discardableResult
    public func send(_ message: [String: Any]) throws -> [String: Any]? {
        guard let jsMessage = JSValue(object: message, in: runner.jsContext) else {
            throw PodError.unableToEncodeMessage
        }

        let resolved = resolvedValue(from: handleFunction.call(withArguments: [jsMessage]))

        guard
            let value = resolved,
            !value.isUndefined,
            !value.isNull
        else {
            return nil
        }

        guard let dictionary = value.toDictionary() as? [String: Any] else {
            throw PodError.invalidReturnValue
        }

        return dictionary
    }

    /// Scans the pod directory for HTML files and preloads hidden HUD instances.
    private func discoverHUDs() {
        guard
            let enumerator = FileManager.default.enumerator(
                at: homeURL,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
        else { return }

        for case let url as URL in enumerator {
            guard url.pathExtension.lowercased() == "html" else { continue }
            let name = url.deletingPathExtension().lastPathComponent.lowercased()
            guard huds[name] == nil else { continue }
            if let hud = createHUD(at: url) {
                logger.log(level: .info, message: "Loaded HUD \"\(name)\" for pod \(self.name)")
                huds[name] = hud
            }
        }
    }

    /// Builds a HUD from the supplied HTML file on the main actor.
    private func createHUD(at url: URL) -> HUD? {
        var created: HUD?
        let work = {
            created = HUD(htmlURL: url)
            created?.hide()
        }

        if Thread.isMainThread {
            // HUD creation touches AppKit/WebKit, so ensure it stays on the main thread.
            work()
        } else {
            DispatchQueue.main.sync(execute: work)
        }
        return created
    }

    /// Determines whether the JSValue appears to be a promise.
    private func isPromise(_ value: JSValue) -> Bool {
        guard value.isObject,
              let then = value.objectForKeyedSubscript("then"),
              then.isObject else { return false }
        return true
    }

    private func resolvedValue(from value: JSValue?) -> JSValue? {
        guard let value else {
            return nil
        }

        if isPromise(value) {
            return PromiseWaiter.waitForResolution(of: value)
        }

        return value
    }

    public override var description: String {
        if huds.isEmpty {
            return "Pod(name: \(name), huds: none)"
        }

        let entries = huds
            .sorted { $0.key < $1.key }
            .map { key, hud in "\(key): \(hud)" }
        return "Pod(name: \(name), huds: \(entries.joined(separator: ", ")))"
    }

}

public enum PodError: Error, CustomStringConvertible {
    case missingScript(URL)
    case missingHandle
    case unableToEncodeMessage
    case invalidReturnValue

    public var description: String {
        switch self {
        case .missingScript(let url):
            return "Pod script not found at \(url.path)"
        case .missingHandle:
            return "Pod did not define a global handle(message) function"
        case .unableToEncodeMessage:
            return "Unable to convert message to JavaScript value"
        case .invalidReturnValue:
            return "Pod returned a value that is not representable as JSON"
        }
    }
}
