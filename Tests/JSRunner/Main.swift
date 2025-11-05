import Foundation

private let jsRunnerTests: [(String, () throws -> Void)] = [
    ("logger forwarding", runLoggerAdapterTests),
    ("call template service from JS", runTemplateAdapterTests),
    ("Promise.all with async template", runAsyncTemplateAdapterTests),
    ("run shell commands concurrently", runCommandRunnerAdapterTests),
    ("return values", runReturnValueTests),
    ("promise returns", runReturnPromiseTests),
    ("throw JS exception", runJavaScriptCoreErrorTests)
]

private let podTests: [(String, () throws -> Void)] = [
    ("pod handles messages", runPodTests)
]

private let hudTests: [(String, () throws -> Void)] = [
    ("hud show/hide", runHUDTests)
]

@main
struct TestMain {
    static func main() {
        var failures = 0

        print("== JSRunner Tests ==")
        failures += runSuite(jsRunnerTests)

        print("\n== Pod Tests ==")
        failures += runSuite(podTests)

        print("\n== HUD Tests ==")
        failures += runSuite(hudTests)

        if failures > 0 {
            exit(1)
        }
    }

    @discardableResult
    private static func runSuite(_ tests: [(String, () throws -> Void)]) -> Int {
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
        return failures
    }
}
