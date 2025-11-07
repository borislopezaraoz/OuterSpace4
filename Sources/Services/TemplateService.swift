// TemplateService.swift
// Provides sample Swift functionality to expose into JavaScript during demos/tests.

import Foundation

// MARK: - TemplateService

/// Example service used by `TemplateAdapter` to show how Swift functionality can be kept separate
/// from adapter glue code.
public final class TemplateService {
    public init() {}

    /// Returns a friendly message that adapters can surface in JavaScript.
    public func example() -> String {
        "Hello from TemplateService.example()"
    }
}
