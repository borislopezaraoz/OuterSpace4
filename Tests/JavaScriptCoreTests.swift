import Foundation

func runJavaScriptCoreErrorTests() throws {
    let runner = try JSRunner()
    do {
        try runner.evaluate(script: "throw new Error('boom');")
        throw TestFailure(message: "Expected JS error to be thrown.")
    } catch JSRunnerError.javaScriptException(let message) {
        guard message.contains("boom") else {
            throw TestFailure(message: "Expected message to contain 'boom', got \(message)")
        }
    }
}
