import Foundation
import JavaScriptCore

/// Adapter that wires the JavaScript `console.log` function to a `ConsoleLogService`.
/// The service decides how to format and output the messages.
public struct ConsoleAdapter: JavaScriptAdapter {
    private let service: ConsoleLogService

    public init(service: ConsoleLogService = ConsoleLogService()) {
        self.service = service
    }

    public func register(in context: JSContext) {
        guard let console = JSValue(newObjectIn: context) else { return }

        let handler = service
        let log: @convention(block) (JSValue) -> Void = { value in
            handler.log(value)
        }

        console.setObject(log, forKeyedSubscript: "log" as NSString)
        context.setObject(console, forKeyedSubscript: "console" as NSString)
    }
}
