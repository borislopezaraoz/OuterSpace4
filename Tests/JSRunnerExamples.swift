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
            TestCase(name: "call Swift.greet from JS", action: testSwiftBinding),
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
    let runner = try JSRunner(adapters: [
        ConsoleAdapter(writer: { logs.append($0) }),
        SwiftBindingsAdapter()
    ])

    _ = try runner.evaluate(script: "console.log('hello world');")

    guard logs == ["hello world"] else {
        throw TestFailure(message: "Expected ['hello world'], got \(logs)")
    }
}

private func testSwiftBinding() throws {
    let runner = try JSRunner(adapters: [
        ConsoleAdapter(),
        SwiftBindingsAdapter()
    ])

    let result = try runner.evaluate(script: "Swift.greet('Jupiter');")
    guard result?.toString() == "Hello, Jupiter from Swift" else {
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
