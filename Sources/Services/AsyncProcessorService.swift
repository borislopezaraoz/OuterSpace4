import Foundation

/// Protocol for services that asynchronously process a single string input.
public protocol AsyncProcessing {
    func process(_ input: String) throws -> String
}

/// Default service used by `AsyncTemplateAdapter`; swap it out with your own
/// implementation when wiring real functionality.
public final class AsyncProcessorService: AsyncProcessing {
    public init() {}

    public func process(_ input: String) throws -> String {
        Thread.sleep(forTimeInterval: 0.05)
        return "processed \(input)"
    }
}
