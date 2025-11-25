import Foundation

func runCommandRunnerTests() throws {
    // GIVEN the concrete command runner,
    let service = CommandRunner()

    // WHEN executing a simple echo command,
    let result = try service.run("echo swift-service")

    // THEN the output contains the echoed text and the exit code is zero.
    guard result.output == "swift-service", result.exitCode == 0 else {
        throw TestFailure(message: "Unexpected command result: \(result)")
    }
}

func runCommandRunnerFailureTests() throws {
    // GIVEN the command runner and an invalid shell command,
    let service = CommandRunner()
    let missingCommand = "outerspace-command-does-not-exist"

    do {
        _ = try service.run(missingCommand)
        throw TestFailure(message: "Expected command to fail but it succeeded")
    } catch let error as CommandRunnerError {
        // THEN it surfaces a detailed non-zero exit error.
        guard case let .nonZeroExit(command, status, _, stderr) = error else {
            throw TestFailure(message: "Unexpected error: \(error)")
        }

        guard command == missingCommand, status != 0 else {
            throw TestFailure(message: "Command or status mismatch: \(command) (\(status))")
        }

        guard stderr.isEmpty == false else {
            throw TestFailure(message: "stderr should contain the shell failure message")
        }

        let description = error.localizedDescription
        guard description.contains("stdout"), description.contains("stderr") else {
            throw TestFailure(message: "Error description missing stdout/stderr context: \(description)")
        }
    }
}
