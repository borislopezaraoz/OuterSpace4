import Foundation

func runLoggerAdapterTests() throws {
    // GIVEN a runner with the logger adapter wired to collect output,
    var logs: [String] = []
    let runner = try JSRunner(adapters: [])
    runner.register([
        LoggerAdapter(service: LoggerService(context: "Test", writer: { logs.append($0) }))
    ])

    // WHEN JavaScript calls log.info,
    _ = try runner.evaluate(script: "log.info('hello world');")

    // THEN the Swift logger records the message.
    guard let entry = logs.first, entry.contains("hello world") else {
        throw TestFailure(message: "Expected log entry containing 'hello world', got \(logs)")
    }
}
