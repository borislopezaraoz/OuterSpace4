// CommandRunnerService.swift
// Executes shell commands and surfaces their output/errors to Swift callers.

import Foundation

// MARK: - CommandRunnerService

public final class CommandRunnerService: CommandExecuting {
    // MARK: Public API

    public init() {}

    /// Executes the given shell command and returns its combined stdout/stderr output.
    public func run(_ command: String) throws -> CommandRunnerResult {
        let task = Process()
        task.launchPath = "/bin/sh"
        task.arguments = ["-c", command]

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe

        do {
            try task.run()
        } catch {
            throw CommandRunnerError.launchFailed(error.localizedDescription)
        }

        task.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let rawOutput = String(data: data, encoding: .utf8) else {
            throw CommandRunnerError.launchFailed("Unable to decode command output")
        }
        let output = rawOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        let status = task.terminationStatus

        if status != 0 {
            throw CommandRunnerError.nonZeroExit(status: status, output: output)
        }

        return CommandRunnerResult(output: output, exitCode: status)
    }
}

// MARK: - Supporting Types

/// Runs shell commands using `/bin/sh -c <command>` and captures combined output.
public protocol CommandExecuting {
    @discardableResult
    func run(_ command: String) throws -> CommandRunnerResult
}

/// Result of executing a shell command.
public struct CommandRunnerResult {
    public let output: String
    public let exitCode: Int32

    public init(output: String, exitCode: Int32) {
        self.output = output
        self.exitCode = exitCode
    }
}

/// Errors that can occur while launching or running a shell command.
public enum CommandRunnerError: Error, CustomStringConvertible {
    case nonZeroExit(status: Int32, output: String)
    case launchFailed(String)

    public var description: String {
        switch self {
        case .nonZeroExit(let status, let output):
            return "Command failed with status \(status): \(output)"
        case .launchFailed(let message):
            return "Command failed to launch: \(message)"
        }
    }
}
