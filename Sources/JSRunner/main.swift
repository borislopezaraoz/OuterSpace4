/// CLI entry point that wires up adapters and executes the provided JavaScript file.
import Foundation
import JavaScriptCore

let arguments = CommandLine.arguments

func printUsage(_ executable: String) {
    fputs("Usage: \(executable) <script.js>\n", stderr)
}

guard arguments.count == 2 else {
    printUsage(arguments.first ?? "runjs")
    exit(1)
}

let scriptPath = arguments[1]
let scriptURL = URL(fileURLWithPath: scriptPath)

do {
    let runner = try buildRunner()
    let value = try runner.evaluateScript(at: scriptURL)
    handleReturnValue(value, in: runner.jsContext)
} catch {
    fputs("\(error)\n", stderr)
    exit(1)
}

private func buildRunner() throws -> JSRunner {
    let runner = try JSRunner()
    runner.register([
        LoggerAdapter(service: LoggerService()),
        CommandRunnerAdapter(service: CommandRunnerService()),
        TemplateAdapter(service: TemplateService()),
        AsyncTemplateAdapter()
    ])
    return runner
}

private func handleReturnValue(_ value: JSValue?, in context: JSContext) {
    guard let value = value, !value.isUndefined else { return }

    if let promise = promiseLike(from: value, in: context) {
        if let resolved = PromiseWaiter.waitForResolution(of: promise) {
            print(prettyDescription(of: resolved))
        }
        return
    }

    print(prettyDescription(of: value))
}

private func promiseLike(from value: JSValue, in context: JSContext) -> JSValue? {
    guard value.isObject else { return nil }
    guard let then = value.objectForKeyedSubscript("then"), then.isObject else { return nil }
    return value
}

private func prettyDescription(of value: JSValue) -> String {
    if value.isArray {
        let elements = value.toArray()?.map { any in String(describing: any) } ?? []
        return "[" + elements.joined(separator: ", ") + "]"
    }

    if value.isObject {
        if let data = try? JSONSerialization.data(withJSONObject: value.toDictionary() ?? [:], options: [.prettyPrinted]),
           let json = String(data: data, encoding: .utf8) {
            return json
        }
    }

    return value.toString() ?? String(describing: value)
}
