/// Core runner that owns a single `JSContext` and evaluates scripts after
/// adapters have been registered to expose Swift functionality.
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

/// Convenience wrapper around `JSContext`.
/// - Construct it once.
/// - Register one or more `JavaScriptAdapter`s.
/// - Call `evaluate` with script content or a file URL.
public final class JSRunner {
    private let context: JSContext

    public init(adapters: [JavaScriptAdapter] = []) throws {
        guard let ctx = JSContext() else {
            throw JSRunnerError.failedToCreateContext
        }

        context = ctx
        register(adapters)
    }

    /// Access to the underlying JavaScriptCore context in case you need lower-level APIs.
    public var jsContext: JSContext {
        context
    }

    /// Register a single adapter. Returns `self` to enable chaining.
    @discardableResult
    public func register(_ adapter: JavaScriptAdapter) -> JSRunner {
        adapter.register(in: context)
        return self
    }

    /// Register multiple adapters in one call.
    public func register(_ adapters: [JavaScriptAdapter]) {
        adapters.forEach { register($0) }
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

    /// Evaluates in-memory JS source code. Pass `fileURL` if you want better stack traces.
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

    /// Builds a runner preloaded with the default adapter set used by pods and the CLI.
    public static func makeStandardRunner() throws -> JSRunner {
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
