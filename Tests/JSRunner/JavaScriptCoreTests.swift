import Foundation

func runJavaScriptCoreErrorTests() throws {
    // GIVEN a runner without custom adapters,
    let runner = try JSRunner()

    // WHEN evaluating a script that throws,
    do {
        try runner.evaluate(script: "throw new Error('boom');")
        throw TestFailure(message: "Expected JS error to be thrown.")
    } catch JSRunnerError.javaScriptException(let message) {
        // THEN the error bubbles up as JSRunnerError with the original message.
        guard message.contains("boom") else {
            throw TestFailure(message: "Expected message to contain 'boom', got \(message)")
        }
    }
}
