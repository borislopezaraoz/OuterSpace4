import Foundation
import JavaScriptCore

/// Bridges `console.log` calls to a Swift closure.
public struct ConsoleAdapter: JavaScriptAdapter {
    private let writer: (String) -> Void

    public init(writer: @escaping (String) -> Void = { print($0) }) {
        self.writer = writer
    }

    public func register(in context: JSContext) {
        guard let console = JSValue(newObjectIn: context) else { return }

        let output = writer
        let log: @convention(block) (JSValue) -> Void = { value in
            if let text = value.toString() {
                output(text)
            } else {
                output(String(describing: value))
            }
        }

        console.setObject(log, forKeyedSubscript: "log" as NSString)
        context.setObject(console, forKeyedSubscript: "console" as NSString)
    }
}
