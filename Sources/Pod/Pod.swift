// Pod.swift
// Loads a pod script, manages its JavaScript context, and preloads associated HUD overlays.

import Foundation
import AppKit
import JavaScriptCore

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

/// A Pod loads `pod.js` from a directory and keeps its JavaScript context alive.
@MainActor
public final class Pod {
    public let homeURL: URL
    private let runner: JSRunner
    private let handleFunction: JSValue
    private var huds: [String: HUD] = [:]
    private let logger = LoggerService()

    /// Loads `pod.js` from the given directory and wires up adapters/HUDs.
    public init(homeURL: URL) throws {
        self.homeURL = homeURL

        let scriptURL = homeURL.appendingPathComponent("pod.js")
        guard FileManager.default.fileExists(atPath: scriptURL.path) else {
            throw PodError.missingScript(scriptURL)
        }

        runner = try Pod.makeRunner()
        _ = try runner.evaluateScript(at: scriptURL)

        guard let handle = runner.jsContext.objectForKeyedSubscript("handle"),
              handle.isObject else {
            throw PodError.missingHandle
        }

        handleFunction = handle
        discoverHUDs()
    }

    /// Sends a message to the pod and returns the JSON result.
    /// Sends a JSON message into the pod and returns the JSON response if available.
    @discardableResult
    public func send(_ message: [String: Any]) throws -> [String: Any]? {
        guard let jsMessage = JSValue(object: message, in: runner.jsContext) else {
            throw PodError.unableToEncodeMessage
        }

        let result = handleFunction.call(withArguments: [jsMessage])

        let valueToInspect: JSValue?

        if let promise = result, isPromise(promise) {
            valueToInspect = PromiseWaiter.waitForResolution(of: promise)
        } else {
            valueToInspect = result
        }

        guard let value = valueToInspect, !value.isUndefined else {
            return nil
        }

        if value.isNull {
            return nil
        }

        guard let dictionary = value.toDictionary() as? [String: Any] else {
            throw PodError.invalidReturnValue
        }

        return dictionary
    }

    /// Returns the sorted list of discovered HUD names.
    public var hudNames: [String] {
        Array(huds.keys).sorted()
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
                huds[name] = hud
            }
        }
    }

    /// Builds a HUD from the supplied HTML file on the main actor.
    private func createHUD(at url: URL) -> HUD? {
        var created: HUD?
        let work = {
            do {
                created = try HUD(htmlURL: url)
                created?.hide()
            } catch {
                self.logger.log(level: .error, message: "Failed to load HUD: \(error.localizedDescription)")
            }
        }

        if Thread.isMainThread {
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

    /// Constructs a `JSRunner` with all default pod adapters.
    private static func makeRunner() throws -> JSRunner {
        let runner = try JSRunner()
        runner.register([
            LoggerAdapter(service: LoggerService()),
            CommandRunnerAdapter(),
            TemplateAdapter(service: TemplateService()),
            AsyncTemplateAdapter()
        ])
        return runner
    }
}
