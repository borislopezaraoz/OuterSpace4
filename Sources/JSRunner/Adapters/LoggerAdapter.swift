// LoggerAdapter.swift
// Routes JavaScript logging calls into LoggerService for uniform output.

import Foundation
import JavaScriptCore

// MARK: - LoggerAdapter

/// Adapter that exposes structured logging methods via the `log` namespace. Each method writes
/// timestamped entries using `LoggerService`.
public struct LoggerAdapter: JavaScriptAdapter {
    // MARK: Private state

    private let namespace: NSString
    private let service: LoggerService

    // MARK: Public API

    public init(
        namespace: String = "log",
        service: LoggerService = LoggerService(context: "LoggerAdapter")
    ) {
        self.namespace = namespace as NSString
        self.service = service
    }

    public func register(in context: JSContext) {
        let api = LoggerAPI(service: service)
        context.setObject(api, forKeyedSubscript: namespace)
    }

}

// MARK: - JavaScript surface

@objc protocol LoggerAPIExports: JSExport {
    func debug(_ message: String)
    func info(_ message: String)
    func warn(_ message: String)
    func error(_ message: String)
}

private final class LoggerAPI: NSObject, LoggerAPIExports {
    private let service: LoggerService

    init(service: LoggerService) {
        self.service = service
    }

    func debug(_ message: String) {
        service.debug(message)
    }

    func info(_ message: String) {
        service.info(message)
    }

    func warn(_ message: String) {
        service.warn(message)
    }

    func error(_ message: String) {
        service.error(message)
    }
}
