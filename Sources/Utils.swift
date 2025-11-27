// Utils.swift
// Generic helper functions shared across modules.

import Foundation

enum Utils {
    enum EnvError: LocalizedError {
        case missing(String)
        case invalidPath(String)
        case notDirectory(String)

        var errorDescription: String? {
            switch self {
            case let .missing(name):
                return "Environment variable \(name) is not set."
            case let .invalidPath(path):
                return "Path does not exist: \(path)"
            case let .notDirectory(path):
                return "Path is not a directory: \(path)"
            }
        }
    }

    /// Returns a directory URL from the given environment variable.
    static func directory(fromEnv name: String) throws -> URL {
        guard let value = ProcessInfo.processInfo.environment[name], !value.isEmpty else {
            throw EnvError.missing(name)
        }
        let url = URL(fileURLWithPath: value, isDirectory: true)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            throw EnvError.invalidPath(value)
        }
        guard isDirectory.boolValue else {
            throw EnvError.notDirectory(value)
        }
        return url
    }

    /// Lists files with the given extension in the provided directory.
    static func files(withExtension ext: String, in directory: URL) throws -> [URL] {
        let entries = try FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        return entries
            .filter { $0.pathExtension.caseInsensitiveCompare(ext) == .orderedSame }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// Parses a JSON string into Foundation objects.
    static func parseJSON(_ text: String) -> Any? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }

    /// Serializes a dictionary into a JSON string.
    static func jsonString(_ object: [String: Any]) -> String? {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
