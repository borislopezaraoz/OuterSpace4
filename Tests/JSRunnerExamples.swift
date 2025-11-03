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
            TestCase(name: "logger forwarding", action: testLoggerAdapter),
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

private func testLoggerAdapter() throws {
    var logs: [String] = []
    let runner = try JSRunner(adapters: [])
    runner.register([
        LoggerAdapter(service: LoggerService(writer: { logs.append($0) }))
    ])

    _ = try runner.evaluate(script: "log.info('hello world');")

    guard let entry = logs.first, entry.contains("hello world") else {
        throw TestFailure(message: "Expected log entry containing 'hello world', got \(logs)")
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
    let runner = try JSRunner()
    let adapter = AsyncTemplateAdapter(service: StubAsyncProcessor())
    runner.register([adapter])

    let promise = try runner.evaluate(script: """
    (async () => {
        const [one, two] = await Promise.all([
            asyncTemplate.process('one'),
            asyncTemplate.process('two')
        ]);
        return [one, two];
    })();
    """)
    guard let resolved = try awaitPromise(promise) else {
        throw TestFailure(message: "Promise resolved to nil")
    }

    guard let array = resolved.toArray() as? [String], array == ["async-one", "async-two"] else {
        throw TestFailure(message: "Unexpected asyncTemplate result: \(resolved.toString() ?? "<nil>")")
    }
}

private func testCommandRunner() throws {
    let stub = StubCommandExecutor()

    let runner = try JSRunner()
    runner.register([
        CommandRunnerAdapter(service: stub)
    ])

    let promise = try runner.evaluate(script: """
    (async () => {
        const results = await Promise.all([
            commandRunner.run('first command'),
            commandRunner.run('second command')
        ]);
        return results.map(r => r.output);
    })();
    """)

    guard let resolved = try awaitPromise(promise),
          let outputs = resolved.toArray() as? [String] else {
        throw TestFailure(message: "Promise did not resolve to an array")
    }

    guard stub.commands == ["first command", "second command"] else {
        throw TestFailure(message: "Expected executor to receive both commands, got \(stub.commands)")
    }

    guard outputs == ["echoed: first command", "echoed: second command"] else {
        throw TestFailure(message: "Unexpected outputs: \(outputs)")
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

private final class StubAsyncProcessor: AsyncProcessing {
    func process(_ input: String) throws -> String {
        "async-\(input)"
    }
}

// MARK: - Helpers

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
