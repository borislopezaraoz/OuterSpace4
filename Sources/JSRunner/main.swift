/// CLI entry point that wires up adapters and runs a JavaScript file.
import Foundation
import JavaScriptCore

// MARK: - Entry point

let args = CommandLine.arguments

func printUsage(_ exec: String) {
    fputs("Usage: \(exec) <script.js>\n", stderr)
}

guard args.count == 2 else {
    printUsage(args.first ?? "runjs")
    exit(1)
}

let scriptURL = URL(fileURLWithPath: args[1])

do {
    let runner = try makeRunner()
    let result = try runner.evaluateScript(at: scriptURL)
    handleResult(result, in: runner.jsContext)
} catch {
    fputs("\(error)\n", stderr)
    exit(1)
}

// MARK: - Runner setup

private func makeRunner() throws -> JSRunner {
    let runner = try JSRunner()
    runner.register([
        LoggerAdapter(service: LoggerService()),
        CommandRunnerAdapter(service: CommandRunnerService()),
        TemplateAdapter(service: TemplateService()),
        AsyncTemplateAdapter()
    ])
    return runner
}

// MARK: - Result handling

/// Handles script return value or resolved Promise.
private func handleResult(_ value: JSValue?, in context: JSContext) {
    guard let value, !value.isUndefined else { return }

    if let promise = findPromise(in: value),
       let resolved = PromiseWaiter.waitForResolution(of: promise) {
        print(describe(resolved))
    } else {
        print(describe(value))
    }
}

/// Detects if the value behaves like a Promise.
private func findPromise(in value: JSValue) -> JSValue? {
    guard value.isObject,
          let then = value.objectForKeyedSubscript("then"),
          then.isObject else { return nil }
    return value
}

/// Produces a human-readable description of a JS value.
private func describe(_ value: JSValue) -> String {
    if value.isArray {
        let items = value.toArray()?.map { String(describing: $0) } ?? []
        return "[\(items.joined(separator: ", "))]"
    }

    if value.isObject,
       let json = try? JSONSerialization.data(withJSONObject: value.toDictionary() ?? [:],
                                              options: [.prettyPrinted]),
       let string = String(data: json, encoding: .utf8) {
        return string
    }

    return value.toString() ?? String(describing: value)
}
