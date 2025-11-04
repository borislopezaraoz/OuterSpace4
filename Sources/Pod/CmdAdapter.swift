import Foundation
import JavaScriptCore

/// Injects `cmd.json` and `cmd.int` helpers into the pod JavaScript context.
struct PodCommandAdapter: JavaScriptAdapter {
    private let service: CommandExecuting
    private let queue: DispatchQueue

    init(service: CommandExecuting = CommandRunnerService(),
         queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated)) {
        self.service = service
        self.queue = queue
    }

    func register(in context: JSContext) {
        let api = PodCommandAPI(context: context, service: service, queue: queue)
        context.setObject(api, forKeyedSubscript: "cmd" as NSString)
    }
}

@objc private protocol PodCommandExports: JSExport {
    func json(_ command: String) -> JSValue
    func int(_ command: String) -> JSValue
}

private final class PodCommandAPI: NSObject, PodCommandExports {
    private let context: JSContext
    private let service: CommandExecuting
    private let queue: DispatchQueue

    init(context: JSContext, service: CommandExecuting, queue: DispatchQueue) {
        self.context = context
        self.service = service
        self.queue = queue
    }

    func json(_ command: String) -> JSValue {
        PromiseFactory.make(in: context) { resolve, _ in
            self.queue.async {
                guard let result = self.run(command),
                      let data = result.output.data(using: .utf8),
                      let json = try? JSONSerialization.jsonObject(with: data),
                      let value = JSValue(object: json, in: self.context) else {
                    resolve(NSNull())
                    return
                }
                resolve(value)
            }
        }
    }

    func int(_ command: String) -> JSValue {
        PromiseFactory.make(in: context) { resolve, _ in
            self.queue.async {
                guard let result = self.run(command) else {
                    resolve(NSNull())
                    return
                }
                let trimmed = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let number = Int(trimmed) else {
                    resolve(NSNull())
                    return
                }
                resolve(number)
            }
        }
    }

    private func run(_ command: String) -> CommandRunnerResult? {
        do {
            let result = try service.run(command)
            guard result.exitCode == 0 else { return nil }
            return result
        } catch {
            return nil
        }
    }
}
