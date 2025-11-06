// PromiseWaiter.swift
// Synchronously waits for JavaScript promises to resolve in command-line contexts.

import Foundation
import JavaScriptCore

/// Utility that keeps the current run loop alive until a JavaScript promise
/// resolves or rejects. Handy for CLI tools that need to wait for async work.
enum PromiseWaiter {
    /// Spins the run loop until the supplied JS promise resolves or times out.
    static func waitForResolution(of value: JSValue?, timeout: TimeInterval = 30.0) -> JSValue? {
        guard let promise = value else { return nil }

        var resolvedValue: JSValue?
        var isResolved = false

        let resolveBlock: @convention(block) (JSValue) -> Void = { value in
            if value.isUndefined || value.isNull {
                resolvedValue = nil
            } else {
                resolvedValue = value
            }
            isResolved = true
        }

        let rejectBlock: @convention(block) (JSValue) -> Void = { error in
            isResolved = true
            fputs("Promise rejected: \(error.toString() ?? "unknown error")\n", stderr)
        }

        promise.invokeMethod("then", withArguments: [unsafeBitCast(resolveBlock, to: AnyObject.self)])
        promise.invokeMethod("catch", withArguments: [unsafeBitCast(rejectBlock, to: AnyObject.self)])

        let deadline = Date().addingTimeInterval(timeout)
        while !isResolved && Date() < deadline {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }

        return resolvedValue
    }
}
