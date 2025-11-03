/// CLI entry point that wires up adapters and executes the provided JavaScript file.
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
    let runner = try JSRunner()
    runner.register([
        ConsoleAdapter(service: ConsoleLogService()),
        CommandRunnerAdapter(service: CommandRunnerService()),
        TemplateAdapter(service: TemplateService()),
        AsyncTemplateAdapter(service: AsyncTemplateService())
    ])

    let value = try runner.evaluateScript(at: scriptURL)
    PromiseWaiter.waitForResolution(of: value)
} catch {
    fputs("\(error)\n", stderr)
    exit(1)
}
