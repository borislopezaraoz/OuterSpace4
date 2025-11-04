import Foundation

let args = CommandLine.arguments

func printUsage(_ exec: String) {
    fputs("Usage: \(exec) [pod-directory]\n", stderr)
}

let homeURL: URL

switch args.count {
case 1:
    let current = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    homeURL = current.appendingPathComponent("Examples/Pods/Windows")
case 2:
    homeURL = URL(fileURLWithPath: args[1])
default:
    printUsage(args.first ?? "pod-runner")
    exit(1)
}

do {
    let pod = try Pod(homeURL: homeURL)
    let response = try pod.send([:]) ?? [:]
    let data = try JSONSerialization.data(withJSONObject: response, options: [.prettyPrinted])
    if let text = String(data: data, encoding: .utf8) {
        print(text)
    } else {
        print(response)
    }
} catch {
    fputs("Pod error: \(error)\n", stderr)
    exit(1)
}
