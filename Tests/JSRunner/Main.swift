import Foundation

private let tests: [(String, () throws -> Void)] = [
    ("logger forwarding", runLoggerAdapterTests),
    ("call template service from JS", runTemplateAdapterTests),
    ("Promise.all with async template", runAsyncTemplateAdapterTests),
    ("run shell commands concurrently", runCommandRunnerAdapterTests),
    ("return values", runReturnValueTests),
    ("promise returns", runReturnPromiseTests),
    ("pod handles messages", runPodTests),
    ("throw JS exception", runJavaScriptCoreErrorTests)
]

@main
struct JSRunnerTestMain {
    static func main() {
        var failures = 0

        for (name, test) in tests {
            do {
                try test()
                print("[PASS] \(name)")
            } catch {
                failures += 1
                fputs("[FAIL] \(name): \(error)\n", stderr)
            }
        }

        if failures > 0 {
            exit(1)
        }
    }
}
