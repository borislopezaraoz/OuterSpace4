// Pod.swift
// Loads a pod script, manages its JavaScript context, and preloads associated HUD overlays.

import AppKit
import Foundation
import JavaScriptCore

// MARK: - Pod

@MainActor
public final class Pod: NSObject {
    // MARK: Public API

    public let homeURL: URL
    public let name: String

    public var onScriptMessage: (([String: Any]) -> Void)?

    public init(homeURL: URL) throws {
        self.homeURL = homeURL
        self.name = homeURL.lastPathComponent

        runner = try Pod.prepareRunner()
        messengerBridge = PodMessengerBridge()

        super.init()

        runner.register(PodMessengerAdapter(bridge: messengerBridge))
        messengerBridge.pod = self
        handleFunction = try Pod.loadHandle(from: runner, in: homeURL)
        discoverHUDs()
    }

    /// Sends a JSON message into the pod and returns the JSON response if available.
    @discardableResult
    public func send(_ message: [String: Any]) throws -> [String: Any]? {
        guard let jsMessage = JSValue(object: message, in: runner.jsContext) else {
            throw PodError.unableToEncodeMessage
        }

        guard let handleFunction else {
            throw PodError.missingHandle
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

    public override var description: String {
        guard !huds.isEmpty else {
            return "Pod(name: \(name), huds: none)"
        }

        let entries = huds
            .sorted { $0.key < $1.key }
            .map { key, hud in "\(key): \(hud)" }
        return "Pod(name: \(name), huds: \(entries.joined(separator: ", ")))"
    }

    // MARK: - Private state

    private let runner: JSRunner
    private var handleFunction: JSValue!
    private var huds: [String: HUD] = [:]
    private let logger = LoggerService(context: "Pod")
    private let messengerBridge: PodMessengerBridge

    // MARK: - Setup helpers

    private static func prepareRunner() throws -> JSRunner {
        try JSRunner.makeStandardRunner()
    }

    private static func loadHandle(from runner: JSRunner, in homeURL: URL) throws -> JSValue {
        let scriptURL = homeURL.appendingPathComponent("pod.js")
        guard FileManager.default.fileExists(atPath: scriptURL.path) else {
            throw PodError.missingScript(scriptURL)
        }

        // Running pod.js defines globals (and could later return pod-level config).
        _ = try runner.evaluateScript(at: scriptURL)

        guard let handle = runner.jsContext.objectForKeyedSubscript("handle"),
              handle.isObject else {
            throw PodError.missingHandle
        }

        return handle
    }

    // MARK: - HUD lifecycle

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
                logger.info("Loaded HUD \"\(name)\" for pod \(self.name)")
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

    // MARK: - Messaging helpers

    private func resolvedValue(from value: JSValue?) -> JSValue? {
        guard let value else {
            return nil
        }

        if isPromise(value) {
            return PromiseWaiter.waitForResolution(of: value)
        }

        return value
    }

    private func isPromise(_ value: JSValue) -> Bool {
        guard value.isObject,
              let then = value.objectForKeyedSubscript("then"),
              then.isObject else { return false }
        return true
    }
}

// MARK: - Pod errors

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

extension Pod {
    func receiveScriptMessage(_ message: [String: Any]) {
        onScriptMessage?(message)
        logger.info("Script message: \(message)")
    }

    func logScriptBridgeWarning(_ message: String) {
        logger.warn(message)
    }
}
