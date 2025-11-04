import Foundation
import JavaScriptCore

/// Adapter that connects the `CommandExecuting` service with JavaScript via
/// the global `commandRunner` namespace and resolves to `{ output, exitCode }`.
/// JavaScript usage: `const { output } = await commandRunner.run("echo hello");`.
public struct CommandRunnerAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let service: CommandExecuting
    private let queue: DispatchQueue

    public init(namespace: String = "commandRunner",
                service: CommandExecuting = CommandRunnerService(),
                queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated)) {
        self.namespace = namespace as NSString
        self.service = service
        self.queue = queue
    }

    public func register(in context: JSContext) {
        let api = CommandRunnerAPI(context: context, service: service, queue: queue)
        context.setObject(api, forKeyedSubscript: namespace)
    }
}

// MARK: - JavaScript surface

@objc protocol CommandRunnerAPIExports: JSExport {
    func run(_ command: String) -> JSValue
    func runSync(_ command: String) -> [String: Any]
}

private final class CommandRunnerAPI: NSObject, CommandRunnerAPIExports {
    private let context: JSContext
    private let service: CommandExecuting
    private let queue: DispatchQueue

    init(context: JSContext,
         service: CommandExecuting,
         queue: DispatchQueue) {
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

    func runSync(_ command: String) -> [String: Any] {
        do {
            let result = try service.run(command)
            return [
                "output": result.output,
                "exitCode": result.exitCode
            ]
        } catch {
            return [
                "output": "",
                "exitCode": -1,
                "error": String(describing: error)
            ]
        }
    }
}
