import Foundation
import JavaScriptCore

/// Adapter that connects the `CommandExecuting` service with JavaScript via
/// the global `commandRunner` namespace and resolves to `{ output, exitCode }`.
/// JavaScript usage: `const { output } = await commandRunner.run("echo hello");`.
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
    func run(_ command: String) -> JSValue
}

private final class Bridge: NSObject, CommandRunnerExports {
    private let context: JSContext
    private let service: CommandExecuting
    private let queue: DispatchQueue

    init(context: JSContext,
         service: CommandExecuting,
         queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated)) {
        self.context = context
        self.service = service
        self.queue = queue
    }

    func run(_ command: String) -> JSValue {
        PromiseFactory.make(in: context) { resolve, reject in
            self.queue.async {
                do {
                    let result = try self.service.run(command)
                    resolve([
                        "output": result.output,
                        "exitCode": result.exitCode
                    ])
                } catch {
                    reject("\(error)")
                }
            }
        }
    }
}
