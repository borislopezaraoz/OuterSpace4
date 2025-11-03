/// Executable examples that double as lightweight tests for the adapters/services.
import Foundation
import JavaScriptCore

private struct TestCase {
    let name: String
    let action: () throws -> Void
}

@main
struct JSRunnerExamples {
    static func main() throws {
        let tests: [TestCase] = [
            TestCase(name: "console.log forwarding", action: testConsoleLog),
            TestCase(name: "call template service from JS", action: testTemplateAdapter),
            TestCase(name: "Promise.all with async template", action: testAsyncTemplateAdapter),
            TestCase(name: "run shell commands concurrently", action: testCommandRunner),
            TestCase(name: "throw JS exception", action: testJavaScriptException)
        ]

        var failures = 0

        for test in tests {
            do {
                try test.action()
                print("[PASS] \(test.name)")
            } catch {
                failures += 1
                fputs("[FAIL] \(test.name): \(error)\n", stderr)
            }
        }

        if failures > 0 {
            exit(1)
        }
    }
}

private func testConsoleLog() throws {
    var logs: [String] = []
    let runner = try JSRunner(adapters: [])
    runner.register([
        ConsoleAdapter(service: ConsoleLogService(writer: { logs.append($0) }))
    ])

    _ = try runner.evaluate(script: "console.log('hello world');")

    guard logs == ["hello world"] else {
        throw TestFailure(message: "Expected ['hello world'], got \(logs)")
    }
}

private func testTemplateAdapter() throws {
    let service = TemplateService()
    let runner = try JSRunner()
    runner.register([
        TemplateAdapter(service: service)
    ])

    let result = try runner.evaluate(script: "template.example();")
    guard result?.toString() == service.example() else {
        throw TestFailure(message: "Unexpected result: \(String(describing: result))")
    }
}

private func testAsyncTemplateAdapter() throws {
    let worker: AsyncTemplateService.Worker = { input, completion in
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) {
            completion(.success("async-\(input)"))
        }
    }
    let service = AsyncTemplateService(worker: worker)

    let runner = try JSRunner()
    runner.register([
        AsyncTemplateAdapter(service: service)
    ])

    let promise = try runner.evaluate(script: "(async () => { return await asyncTemplate.runAll(['one', 'two']); })();")
    guard let resolved = try awaitPromise(promise) else {
        throw TestFailure(message: "Promise resolved to nil")
    }

    guard let array = resolved.toArray() as? [String], array == ["async-one", "async-two"] else {
        throw TestFailure(message: "Unexpected asyncTemplate result: \(resolved.toString() ?? "<nil>")")
    }
}

private func testCommandRunner() throws {
    let stub = StubCommandExecutor()
    var logs: [String] = []

    let runner = try JSRunner()
    runner.register([
        ConsoleAdapter(service: ConsoleLogService(writer: { logs.append($0) })),
        CommandRunnerAdapter(service: stub)
    ])

    _ = try runner.evaluate(script: """
    (async () => {
        const first = commandRunner.run('first command');
        const second = commandRunner.run('second command');
        const results = await Promise.all([first, second]);
        console.log(results.map(r => r.output).join(','));
    })();
    """)

    try waitUntil({ logs.count == 1 }, timeout: 2)

    guard stub.commands == ["first command", "second command"] else {
        throw TestFailure(message: "Expected executor to receive both commands, got \(stub.commands)")
    }

    guard logs == ["echoed: first command,echoed: second command"] else {
        throw TestFailure(message: "Unexpected log output: \(logs)")
    }
}

private func testJavaScriptException() throws {
    let runner = try JSRunner()
    do {
        try runner.evaluate(script: "throw new Error('boom');")
        throw TestFailure(message: "Expected JS error to be thrown.")
    } catch JSRunnerError.javaScriptException(let message) {
        guard message.contains("boom") else {
            throw TestFailure(message: "Expected message to contain 'boom', got '\(message)'")
        }
    }
}

private struct TestFailure: Error, CustomStringConvertible {
    let message: String

    var description: String { message }
}

// MARK: - Test doubles

private final class StubCommandExecutor: CommandExecuting {
    var commands: [String] = []

    func run(_ command: String) throws -> CommandRunnerResult {
        commands.append(command)
        return CommandRunnerResult(output: "echoed: \(command)", exitCode: 0)
    }
}

// MARK: - Helpers

private func waitUntil(_ condition: @escaping () -> Bool, timeout: TimeInterval) throws {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition() && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
    }

    if !condition() {
        throw TestFailure(message: "Timed out waiting for condition")
    }
}

private func awaitPromise(_ promise: JSValue?, timeout: TimeInterval = 2.0) throws -> JSValue? {
    guard let promise = promise else { return nil }

    var resolvedValue: JSValue?
    var rejectionMessage: String?

    let resolveBlock: @convention(block) (JSValue) -> Void = { value in
        resolvedValue = value
    }

    let rejectBlock: @convention(block) (JSValue) -> Void = { error in
        rejectionMessage = error.toString()
    }

    promise.invokeMethod("then", withArguments: [unsafeBitCast(resolveBlock, to: AnyObject.self)])
    promise.invokeMethod("catch", withArguments: [unsafeBitCast(rejectBlock, to: AnyObject.self)])

    let deadline = Date().addingTimeInterval(timeout)
    while resolvedValue == nil && rejectionMessage == nil && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
    }

    if let message = rejectionMessage {
        throw TestFailure(message: "Promise rejected: \(message)")
    }

    guard let value = resolvedValue else {
        throw TestFailure(message: "Timed out awaiting promise")
    }

    return value
}
