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
    public func debug(_ value: Any?) {
        write(level: .debug, value: value)
    }

    /// Logs an informational message.
    public func info(_ value: Any?) {
        write(level: .info, value: value)
    }

    /// Logs a warning message.
    public func warn(_ value: Any?) {
        write(level: .warn, value: value)
    }

    /// Logs an error message.
    public func error(_ value: Any?) {
        write(level: .error, value: value)
    }

    // MARK: Private state

    private func write(level: Level, value: Any?) {
        let message = describe(value)
        let timestamp = formatter.string(from: clock())
        writer("\(timestamp) \(level.symbol) \(paddedContext)\(message)")
    }

    private static func pad(_ string: String) -> String {
        let length = string.count
        guard length < minimumContextWidth else { return string }
        let padding = String(repeating: " ", count: minimumContextWidth - length)
        return string + padding
    }

    private func describe(_ value: Any?) -> String {
        guard let value else { return "null" }

        if let string = value as? String { return string }

        if let error = value as? Error { return error.localizedDescription }

        if JSONSerialization.isValidJSONObject(value),
           let data = try? JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted]),
           let text = String(data: data, encoding: .utf8) {
            return text
        }

        if let array = value as? [Any] {
            return array.map { String(describing: $0) }.joined(separator: ", ")
        }

        return String(describing: value)
    }
}
