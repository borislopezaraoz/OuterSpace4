import Foundation

let current = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let homeURL = current.appendingPathComponent("Examples/Pods/Windows")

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
