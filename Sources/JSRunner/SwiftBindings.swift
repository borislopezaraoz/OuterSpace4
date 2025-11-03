import Foundation
import JavaScriptCore

/// Implement the functions that should be callable from JavaScript.
@objc public protocol SwiftBindingsExports: JSExport {
    func hello() -> String
    func greet(_ name: String) -> String
}

/// Concrete implementation of the exported interface.
@objc public final class SwiftBindings: NSObject, SwiftBindingsExports {
    public override init() {
        super.init()
    }

    public func hello() -> String {
        "hello from swift"
    }

    public func greet(_ name: String) -> String {
        "Hello, \(name) from Swift"
    }
}

/// Adapter that drops the Swift bindings into the JS runtime.
public struct SwiftBindingsAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let bindingsFactory: () -> (NSObject & SwiftBindingsExports)

    public init(namespace: String = "Swift",
                bindingsFactory: @escaping () -> (NSObject & SwiftBindingsExports) = { SwiftBindings() }) {
        self.namespace = namespace as NSString
        self.bindingsFactory = bindingsFactory
    }

    public func register(in context: JSContext) {
        context.setObject(bindingsFactory(), forKeyedSubscript: namespace)
    }
}
