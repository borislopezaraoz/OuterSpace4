import Foundation
import JavaScriptCore

/// Simple Swift CLI that loads and executes a JavaScript file via JavaScriptCore.

let arguments = CommandLine.arguments

guard arguments.count == 2 else {
    let executable = arguments.first ?? "runjs"
    // Expect exactly one argument: path to the JavaScript source file.
    fputs("Usage: \(executable) <script.js>\n", stderr)
    exit(1)
}

let scriptPath = arguments[1]
let scriptURL = URL(fileURLWithPath: scriptPath)

let script: String
do {
    // Load the entire JS source into memory using UTF-8.
    script = try String(contentsOf: scriptURL, encoding: .utf8)
} catch {
    // Bubble up file read issues to stderr.
    fputs("Failed to read script at \(scriptPath): \(error)\n", stderr)
    exit(1)
}

guard let context = JSContext() else {
    // Abort early if the JavaScript engine cannot be created.
    fputs("Unable to create JavaScript context.\n", stderr)
    exit(1)
}

context.exceptionHandler = { _, exception in
    // Forward uncaught JavaScript exceptions to stderr and stop the process.
    if let exception = exception {
        fputs("JavaScript error: \(exception)\n", stderr)
    }
    exit(1)
}

let console = JSValue(newObjectIn: context)
let consoleLog: @convention(block) (JSValue) -> Void = { value in
    // Provide a Swift implementation of console.log for the JS runtime.
    if let text = value.toString() {
        print(text)
    } else {
        print(String(describing: value))
    }
}
console?.setObject(consoleLog, forKeyedSubscript: "log" as NSString)
context.setObject(console, forKeyedSubscript: "console" as NSString)

guard let result = context.evaluateScript(script) else {
    // Report evaluation failures (should not happen if no exception is thrown).
    fputs("Failed to evaluate script.\n", stderr)
    exit(1)
}

if !result.isUndefined {
    // If the script returns a value, print it for convenience.
    if let text = result.toString() {
        print(text)
    } else {
        print(result)
    }
}
