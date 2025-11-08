// LoggerService.swift
// Centralized logger for emitting timestamped messages across the toolkit.

import Foundation

// MARK: - LoggerService

/// Formats log entries with timestamp, severity symbol, and message.
public final class LoggerService {
    // MARK: Private state

    private static let minimumContextWidth = 10

    private let paddedContext: String
    private let writer: (String) -> Void
    private let clock: () -> Date
    private let formatter: DateFormatter
    private let context: String

    // MARK: Public API

    public enum Level: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warn = "WARN"
        case error = "ERROR"

        var symbol: String {
            switch self {
            case .debug: return "🔍"
            case .info:  return "ℹ️"
            case .warn:  return "⚠️"
            case .error: return "⛔️"
            }
        }
    }

    public init(
        context: String,
        writer: @escaping (String) -> Void = { print($0) },
        clock: @escaping () -> Date = Date.init
    ) {
        self.context = context
        self.paddedContext = LoggerService.pad(context)
        self.writer = writer
        self.clock = clock
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "HH:mm:ss.SSS"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        self.formatter = dateFormatter
    }

    /// Logs a debug message.
    public func debug(_ message: String) {
        write(level: .debug, message: message)
    }

    /// Logs an informational message.
    public func info(_ message: String) {
        write(level: .info, message: message)
    }

    /// Logs a warning message.
    public func warn(_ message: String) {
        write(level: .warn, message: message)
    }

    /// Logs an error message.
    public func error(_ message: String) {
        write(level: .error, message: message)
    }

    // MARK: Private state

    private func write(level: Level, message: String) {
        let timestamp = formatter.string(from: clock())
        writer("\(timestamp) \(level.symbol) \(paddedContext)\(message)")
    }

    private static func pad(_ string: String) -> String {
        let length = string.count
        guard length < minimumContextWidth else { return string }
        let padding = String(repeating: " ", count: minimumContextWidth - length)
        return string + padding
    }
}
