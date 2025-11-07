/// CLI entry point that wires up adapters and runs a JavaScript file.
import Foundation
import JavaScriptCore

// MARK: - Entry Point

let arguments = CommandLine.arguments
run(arguments: arguments)

// MARK: - Top-level runner

private func run(arguments: [String]) {
    guard arguments.count == 2 else {
        printUsage(arguments.first ?? "runjs")
        exit(1)
    }

    let scriptURL = URL(fileURLWithPath: arguments[1])

    do {
        let runner = try JSRunner.makeStandardRunner()
        let result = try runner.evaluateScript(at: scriptURL)
        handleResult(result, in: runner.jsContext)
    } catch {
        fputs("\(error)\n", stderr)
        exit(1)
    }
}

private func printUsage(_ exec: String) {
    fputs("Usage: \(exec) <script.js>\n", stderr)
}

// MARK: - Result handling

/// Handles script return value or resolved Promise.
private func handleResult(_ value: JSValue?, in context: JSContext) {
    guard let value, !value.isUndefined else { return }

    if let promise = findPromise(in: value) {
        if let resolved = PromiseWaiter.waitForResolution(of: promise) {
            print(describe(resolved))
        }
        return
    }

    print(describe(value))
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
    if let object = value.toObject(),
       let data = try? JSONSerialization.data(withJSONObject: object,
                                              options: [.prettyPrinted, .fragmentsAllowed]),
       let string = String(data: data, encoding: .utf8) {
        return string
    }

    return value.toString() ?? String(describing: value)
}
