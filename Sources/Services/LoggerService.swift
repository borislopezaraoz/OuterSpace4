// LoggerService.swift
// Centralized logger for emitting timestamped messages across the toolkit.

import Foundation

/// Formats log entries with timestamp, severity symbol, and message.
public final class LoggerService {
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

    private let writer: (String) -> Void
    private let clock: () -> Date
    private let formatter: DateFormatter

    public init(writer: @escaping (String) -> Void = { print($0) },
                clock: @escaping () -> Date = Date.init) {
        self.writer = writer
        self.clock = clock
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        self.formatter = dateFormatter
    }

    /// Writes a formatted log entry using the configured writer.
    public func log(level: Level, message: String) {
        let timestamp = formatter.string(from: clock())
        writer("\(timestamp) \(level.symbol) [\(level.rawValue)] \(message)")
    }
}
