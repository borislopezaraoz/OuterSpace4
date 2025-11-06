// AsyncTemplateAdapter.swift
// Exposes asynchronous Swift processing as a promise-friendly API inside JavaScript.

import Foundation
import JavaScriptCore

/// Promise-based adapter that forwards single operations to an `AsyncProcessing`
/// service. JavaScript coordinates concurrency by awaiting multiple promises.
public struct AsyncTemplateAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let queue: DispatchQueue
    private let service: AsyncProcessing

    /// - Parameters:
    ///   - namespace: JavaScript global that will host the API.
    ///   - queue: Dispatch queue used to run the Swift work.
    ///   - service: Swift implementation that performs the actual work. Provide
    ///     your own instance to integrate with real services.
    public init(namespace: String = "asyncTemplate",
                queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated),
                service: AsyncProcessing = AsyncProcessorService()) {
        self.namespace = namespace as NSString
        self.queue = queue
        self.service = service
    }

    public func register(in context: JSContext) {
        let api = AsyncTemplateAPI(context: context, queue: queue, service: service)
        context.setObject(api, forKeyedSubscript: namespace)
    }
}

@objc protocol AsyncTemplateAPIExports: JSExport {
    func process(_ input: String) -> JSValue
}

private final class AsyncTemplateAPI: NSObject, AsyncTemplateAPIExports {
    private let context: JSContext
    private let queue: DispatchQueue
    private let service: AsyncProcessing

    init(context: JSContext,
         queue: DispatchQueue,
         service: AsyncProcessing) {
        self.context = context
        self.queue = queue
        self.service = service
    }

    /// Processes a string via the Swift service and resolves with the result.
    func process(_ input: String) -> JSValue {
        PromiseFactory.make(in: context) { resolve, reject in
            self.queue.async {
                do {
                    // Hand off to the Swift service (replace with your own implementation).
                    let value = try self.service.process(input)
                    resolve(value)
                } catch {
                    reject("\(error)")
                }
            }
        }
    }
}
