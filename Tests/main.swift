// main.swift (Test Harness)
// Minimal entry point that runs the suite of manual Swift integration tests.

import Foundation

@main
struct TestMain {
    static let serviceTests: [(String, () throws -> Void)] = [
        ("command runner executes shell commands", runCommandRunnerTests),
        ("command runner surfaces shell failures", runCommandRunnerFailureTests)
    ]

    /// Runs each test suite and exits with a non-zero status on failure.
    static func main() {
        var failures = 0

        print("== Service Tests ==")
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
