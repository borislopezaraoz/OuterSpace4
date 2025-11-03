import Foundation
import JavaScriptCore

/// Adapter that exposes logging functions via the `console` namespace.
/// Mirrors the synchronous pattern used by all non-Promise adapters.
public struct ConsoleAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let service: ConsoleLogService

    public init(namespace: String = "console",
                service: ConsoleLogService = ConsoleLogService()) {
        self.namespace = namespace as NSString
        self.service = service
    }

    public func register(in context: JSContext) {
        let api = ConsoleAPI(service: service)
        context.setObject(api, forKeyedSubscript: namespace)
    }
}

@objc protocol ConsoleAPIExports: JSExport {
    func log(_ value: JSValue)
}

private final class ConsoleAPI: NSObject, ConsoleAPIExports {
    private let service: ConsoleLogService

    init(service: ConsoleLogService) {
        self.service = service
    }

    func log(_ value: JSValue) {
        service.log(value)
    }
}
