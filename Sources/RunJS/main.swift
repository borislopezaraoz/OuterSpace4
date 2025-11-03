import Foundation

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
    let runner = try JSRunner(adapters: [
        ConsoleAdapter(),
        SwiftBindingsAdapter()
    ])

    _ = try runner.evaluateScript(at: scriptURL)
} catch {
    fputs("\(error)\n", stderr)
    exit(1)
}
