import Foundation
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
public final class Pod {
    public let homeURL: URL
    private let runner: JSRunner
    private let handleFunction: JSValue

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
    }

    /// Sends a message to the pod and returns the JSON result.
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

    private func isPromise(_ value: JSValue) -> Bool {
        guard value.isObject,
              let then = value.objectForKeyedSubscript("then"),
              then.isObject else { return false }
        return true
    }

    private static func makeRunner() throws -> JSRunner {
        let runner = try JSRunner()
        runner.register([
            LoggerAdapter(service: LoggerService()),
            CommandRunnerAdapter(service: CommandRunnerService()),
            TemplateAdapter(service: TemplateService()),
            AsyncTemplateAdapter(),
        PodCommandAdapter(),
        PodCommandAdapter()
        ])
        return runner
    }
}
