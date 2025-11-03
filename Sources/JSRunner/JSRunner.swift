import Foundation
import JavaScriptCore

public enum JSRunnerError: Error, CustomStringConvertible {
    case failedToCreateContext
    case failedToLoadScript(URL, underlying: Error)
    case javaScriptException(String)

    public var description: String {
        switch self {
        case .failedToCreateContext:
            return "Unable to create JavaScript context."
        case .failedToLoadScript(let url, let underlying):
            return "Failed to load script at \(url.path): \(underlying.localizedDescription)"
        case .javaScriptException(let message):
            return "JavaScript error: \(message)"
        }
    }
}

/// High-level API for running JavaScript code through JavaScriptCore.
public final class JSRunner {
    private let context: JSContext

    public init(adapters: [JavaScriptAdapter] = [ConsoleAdapter()]) throws {
        guard let ctx = JSContext() else {
            throw JSRunnerError.failedToCreateContext
        }

        context = ctx
        adapters.forEach { $0.register(in: ctx) }
    }

    /// Evaluates JS source code from disk.
    @discardableResult
    public func evaluateScript(at url: URL) throws -> JSValue? {
        let script: String
        do {
            script = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw JSRunnerError.failedToLoadScript(url, underlying: error)
        }

        return try evaluate(script: script, fileURL: url)
    }

    /// Evaluates in-memory JS source code.
    @discardableResult
    public func evaluate(script: String, fileURL: URL? = nil) throws -> JSValue? {
        var capturedException: JSValue?
        context.exceptionHandler = { _, exception in
            capturedException = exception
        }

        let result = context.evaluateScript(script, withSourceURL: fileURL)

        if let exception = capturedException ?? context.exception {
            throw JSRunnerError.javaScriptException(exception.toString() ?? "Unknown error")
        }

        guard let value = result else {
            return nil
        }

        return value.isUndefined ? nil : value
    }
}
