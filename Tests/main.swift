// main.swift (Test Harness)
// Minimal entry point that runs the suite of manual Swift integration tests.

import Foundation

@main
struct TestMain {
    static let jsRunnerTests: [(String, () throws -> Void)] = [
        ("logger forwarding", runLoggerAdapterTests),
        ("call template service from JS", runTemplateAdapterTests),
        ("Promise.all with async template", runAsyncTemplateAdapterTests),
        ("run shell commands concurrently", runCommandRunnerAdapterTests),
        ("return values", runReturnValueTests),
        ("promise returns", runReturnPromiseTests),
        ("throw JS exception", runJavaScriptCoreErrorTests)
    ]

    static let podTests: [(String, () throws -> Void)] = [
        ("pod handles messages", runPodTests)
    ]

    static let serviceTests: [(String, () throws -> Void)] = [
        ("command runner service executes shell commands", runCommandRunnerServiceTests)
    ]

    /// Runs each test suite and exits with a non-zero status on failure.
    static func main() {
        var failures = 0

        print("== JSRunner Tests ==")
        failures += runSuite(jsRunnerTests)

        print("\n== Pod Tests ==")
        failures += runSuite(podTests)

        print("\n== Service Tests ==")
        failures += runSuite(serviceTests)

        if failures > 0 {
            exit(1)
        }
    }

    @discardableResult
    /// Executes a group of tests and prints pass/fail markers.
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
