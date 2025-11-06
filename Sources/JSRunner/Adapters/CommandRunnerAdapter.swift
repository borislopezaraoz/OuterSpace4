// CommandRunnerAdapter.swift
// Bridges shell command execution into the JavaScript runtime with convenience helpers.

import Foundation
import JavaScriptCore

/// Adapter that exposes shell helpers to JavaScript. The namespace defaults to `cmd`.
public struct CommandRunnerAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let service: CommandExecuting
    private let queue: DispatchQueue

    public init(namespace: String = "cmd",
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
    func json(_ command: String) -> JSValue
    func int(_ command: String) -> JSValue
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

    /// Runs a shell command and resolves with output and exit code.
    func run(_ command: String) -> JSValue {
        execute(command) { result in
            [
                "output": result.output,
                "exitCode": result.exitCode
            ]
        }
    }

    /// Runs a shell command that returns JSON, resolving with the parsed object.
    func json(_ command: String) -> JSValue {
        execute(command) { result in
            guard let data = result.output.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) else {
                return NSNull()
            }
            return json
        }
    }

    /// Runs a shell command whose output should be an integer.
    func int(_ command: String) -> JSValue {
        execute(command) { result in
            let trimmed = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
            return Int(trimmed) ?? NSNull()
        }
    }

        /// Runs a shell command on a background queue and resolves a JS promise with the transformed output.
    private func execute(_ command: String,
                         transform: @escaping (CommandRunnerResult) -> Any) -> JSValue {
        PromiseFactory.make(in: context) { resolve, _ in
            self.queue.async {
                do {
                    let result = try self.service.run(command)
                    guard result.exitCode == 0 else {
                        resolve(NSNull())
                        return
                    }

                    let value = transform(result)
                    if let jsValue = JSValue(object: value, in: self.context) {
                        resolve(jsValue)
                    } else if value is NSNull {
                        resolve(NSNull())
                    } else {
                        resolve(NSNull())
                    }
                } catch {
                    resolve(NSNull())
                }
            }
        }
    }
}
