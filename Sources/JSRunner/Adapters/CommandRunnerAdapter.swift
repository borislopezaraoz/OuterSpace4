import Foundation
import JavaScriptCore

/// Adapter that connects the `CommandExecuting` service with JavaScript via
/// the global `commandRunner` namespace.
/// JavaScript usage: `commandRunner.run("echo hello")`.
public struct CommandRunnerAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let service: CommandExecuting

    public init(namespace: String = "commandRunner",
                service: CommandExecuting = CommandRunnerService()) {
        self.namespace = namespace as NSString
        self.service = service
    }

    public func register(in context: JSContext) {
        let bridge = Bridge(context: context, service: service)
        context.setObject(bridge, forKeyedSubscript: namespace)
    }
}

// MARK: - JavaScript surface

@objc protocol CommandRunnerExports: JSExport {
    func run(_ command: String) -> String
}

private final class Bridge: NSObject, CommandRunnerExports {
    private let context: JSContext
    private let service: CommandExecuting

    init(context: JSContext, service: CommandExecuting) {
        self.context = context
        self.service = service
    }

    func run(_ command: String) -> String {
        do {
            let result = try service.run(command)
            return result.output
        } catch {
            context.exception = JSValue(newErrorFromMessage: "\(error)", in: context)
            return ""
        }
    }
}
