import Foundation

@main
struct PodRunner {
    static func main() {
        let args = CommandLine.arguments
        let podPath: String

        if args.count > 1 {
            podPath = args[1]
        } else {
            let current = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            podPath = current.appendingPathComponent("Examples/Pods/Windows").path
        }

        let homeURL = URL(fileURLWithPath: podPath)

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
    }
}
