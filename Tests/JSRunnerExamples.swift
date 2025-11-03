/// Executable examples that double as lightweight tests for the adapters/services.
import Foundation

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
            TestCase(name: "run shell command via adapter", action: testCommandRunner),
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

private func testCommandRunner() throws {
    let stub = StubCommandExecutor()

    let runner = try JSRunner()
    runner.register([
        ConsoleAdapter(service: ConsoleLogService(writer: { _ in })),
        CommandRunnerAdapter(service: stub)
    ])

    let result = try runner.evaluate(script: "commandRunner.run('echo hello');")

    guard stub.commands == ["echo hello"] else {
        throw TestFailure(message: "Expected executor to receive command, got \(stub.commands)")
    }

    guard result?.toString() == "echoed: echo hello" else {
        throw TestFailure(message: "Unexpected result: \(String(describing: result))")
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
