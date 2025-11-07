import Foundation

func runCommandRunnerServiceTests() throws {
    // GIVEN the concrete command runner service,
    let service = CommandRunnerService()

    // WHEN executing a simple echo command,
    let result = try service.run("echo swift-service")

    // THEN the output contains the echoed text and the exit code is zero.
    guard result.output == "swift-service", result.exitCode == 0 else {
        throw TestFailure(message: "Unexpected command result: \(result)")
    }
}
