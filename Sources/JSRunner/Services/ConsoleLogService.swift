import Foundation
import JavaScriptCore

/// Handles all console logging from JavaScript by converting `JSValue` objects
/// into printable strings and forwarding them to the supplied writer closure.
public final class ConsoleLogService {
    private let writer: (String) -> Void

    public init(writer: @escaping (String) -> Void = { print($0) }) {
        self.writer = writer
    }

    public func log(_ value: JSValue) {
        if let text = value.toString() {
            writer(text)
        } else {
            writer(String(describing: value))
        }
    }
}
