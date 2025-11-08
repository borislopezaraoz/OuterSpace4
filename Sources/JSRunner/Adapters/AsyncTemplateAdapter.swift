// AsyncTemplateAdapter.swift
// Exposes asynchronous Swift processing as a promise-friendly API inside JavaScript.

import Foundation
import JavaScriptCore

// MARK: - AsyncTemplateAdapter

/// Promise-based adapter that forwards single operations to an `AsyncProcessing` service.
public struct AsyncTemplateAdapter: JavaScriptAdapter {
    // MARK: Private state

    private let namespace: NSString
    private let queue: DispatchQueue
    private let service: AsyncProcessing

    // MARK: Public API

    /// - Parameters:
    ///   - namespace: JavaScript global that will host the API.
    ///   - queue: Dispatch queue used to run the Swift work.
    ///   - service: Swift implementation that performs the actual work. Provide your own instance to
    ///     integrate with real services.
    public init(
        namespace: String = "asyncTemplate",
        queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated),
        service: AsyncProcessing = AsyncProcessorService()
    ) {
        self.namespace = namespace as NSString
        self.queue = queue
        self.service = service
    }

    public func register(in context: JSContext) {
        let api = AsyncTemplateAPI(context: context, queue: queue, service: service)
        context.setObject(api, forKeyedSubscript: namespace)
    }

}

// MARK: - JavaScript surface

@objc protocol AsyncTemplateAPIExports: JSExport {
    func process(_ input: String) -> JSValue
}

private final class AsyncTemplateAPI: NSObject, AsyncTemplateAPIExports {
    private let context: JSContext
    private let queue: DispatchQueue
    private let service: AsyncProcessing

    init(
        context: JSContext,
        queue: DispatchQueue,
        service: AsyncProcessing
    ) {
        self.context = context
        self.queue = queue
        self.service = service
    }

    /// Processes a string via the Swift service and resolves with the result.
    func process(_ input: String) -> JSValue {
        PromiseFactory.make(in: context) { resolve, reject in
            self.queue.async {
                do {
                    let value = try self.service.process(input)
                    resolve(value)
                } catch {
                    reject("\(error)")
                }
            }
        }
    }
}
