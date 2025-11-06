// TestUtilities.swift
// Shared helpers for the lightweight test harness (promise waiting, run-loop spinning).

import Foundation
import JavaScriptCore

/// Waits for a JS promise to resolve or throws if it rejects/times out.
func awaitPromise(_ promise: JSValue?, timeout: TimeInterval = 2.0) throws -> JSValue? {
    guard let promise = promise else { return nil }

    var resolvedValue: JSValue?
    var rejectionMessage: String?

    let resolveBlock: @convention(block) (JSValue) -> Void = { value in
        resolvedValue = value
    }

    let rejectBlock: @convention(block) (JSValue) -> Void = { error in
        rejectionMessage = error.toString()
    }

    promise.invokeMethod("then", withArguments: [unsafeBitCast(resolveBlock, to: AnyObject.self)])
    promise.invokeMethod("catch", withArguments: [unsafeBitCast(rejectBlock, to: AnyObject.self)])

    let deadline = Date().addingTimeInterval(timeout)
    while resolvedValue == nil && rejectionMessage == nil && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
    }

    if let message = rejectionMessage {
        throw TestFailure(message: "Promise rejected: \(message)")
    }

    guard let value = resolvedValue else {
        throw TestFailure(message: "Timed out awaiting promise")
    }

    return value
}

/// Convenience error type used by the manual tests.
struct TestFailure: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

/// Keeps the main run loop active for the specified interval.
func spinRunLoop(for interval: TimeInterval) {
    let deadline = Date().addingTimeInterval(interval)
    while Date() < deadline {
        RunLoop.current.run(mode: .default, before: deadline)
    }
}
