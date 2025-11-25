// CommandRunner.swift
// Executes shell commands and surfaces their output/errors to Swift callers.

import Foundation

// MARK: - CommandRunner

public final class CommandRunner: CommandExecuting {
    // MARK: Public API

    public init() {}

    /// Executes the given shell command and returns its combined stdout/stderr output.
    public func run(_ command: String) throws -> CommandRunnerResult {
        let task = Process()
        task.launchPath = "/bin/sh"
        task.arguments = ["-c", command]

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        task.standardOutput = stdoutPipe
        task.standardError = stderrPipe

        do {
            try task.run()
        } catch {
            throw CommandRunnerError.launchFailed(command: command, reason: error.localizedDescription)
        }

        task.waitUntilExit()

        let stdout = CommandRunner.readString(from: stdoutPipe)
        let stderr = CommandRunner.readString(from: stderrPipe)
        let status = task.terminationStatus

        if status != 0 {
            throw CommandRunnerError.nonZeroExit(
                command: command,
                status: status,
                stdout: stdout,
                stderr: stderr
            )
        }

        return CommandRunnerResult(stdout: stdout, stderr: stderr, exitCode: status)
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
    public let stdout: String
    public let stderr: String
    public let exitCode: Int32

    /// Backwards-compatible alias for stdout.
    public var output: String { stdout }

    public init(stdout: String, stderr: String, exitCode: Int32) {
        self.stdout = stdout
        self.stderr = stderr
        self.exitCode = exitCode
    }
}

/// Errors that can occur while launching or running a shell command.
public enum CommandRunnerError: Error, CustomStringConvertible, LocalizedError {
    case nonZeroExit(command: String, status: Int32, stdout: String, stderr: String)
    case launchFailed(command: String, reason: String)

    public var description: String {
        switch self {
        case let .nonZeroExit(command, status, stdout, stderr):
            return """
            Command failed!
            command: `\(command)`
            status: \(status)
            stdout: \(stdout)
            stderr: \(stderr)
            """
        case let .launchFailed(command, reason):
            return """
            Command failed to launch
            command: `\(command)`
            reason: \(reason)
            """
        }
    }

    public var errorDescription: String? { description }
}

private extension CommandRunner {
    static func readString(from pipe: Pipe) -> String {
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}
