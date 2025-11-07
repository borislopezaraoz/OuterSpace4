import Foundation

func runLoggerAdapterTests() throws {
    var logs: [String] = []
    let runner = try JSRunner(adapters: [])
    runner.register([
        LoggerAdapter(service: LoggerService(context: "Test", writer: { logs.append($0) }))
    ])

    _ = try runner.evaluate(script: "log.info('hello world');")

    guard let entry = logs.first, entry.contains("hello world") else {
        throw TestFailure(message: "Expected log entry containing 'hello world', got \(logs)")
    }
}
