// AsyncProcessorService.swift
// Provides a simple async processing service used by adapters that expect a quick background task.

import Foundation

// MARK: - AsyncProcessorService

/// Default service used by `AsyncTemplateAdapter`; swap it out with your own implementation when wiring
/// real functionality.
public final class AsyncProcessorService: AsyncProcessing {
    public init() {}

    /// Simulates asynchronous work that returns a processed string.
    public func process(_ input: String) throws -> String {
        Thread.sleep(forTimeInterval: 0.05)
        return "processed \(input)"
    }
}

// MARK: - AsyncProcessing

/// Protocol for services that asynchronously process a single string input.
public protocol AsyncProcessing {
    func process(_ input: String) throws -> String
}
