// TemplateAdapter.swift
// Sample synchronous adapter showing how to expose Swift services to JavaScript.

import Foundation
import JavaScriptCore

// MARK: - TemplateAdapter

/// Copy-friendly adapter that demonstrates the synchronous pattern:
/// keep business logic inside `TemplateService` and expose it under a namespace.
public struct TemplateAdapter: JavaScriptAdapter {
    // MARK: Private state

    private let namespace: NSString
    private let service: TemplateService

    // MARK: Public API

    public init(
        namespace: String = "template",
        service: TemplateService = TemplateService()
    ) {
        self.namespace = namespace as NSString
        self.service = service
    }

    public func register(in context: JSContext) {
        let api = TemplateAPI(service: service)
        context.setObject(api, forKeyedSubscript: namespace)
    }

}

// MARK: - JavaScript surface

@objc protocol TemplateAPIExports: JSExport {
    func example() -> String
}

private final class TemplateAPI: NSObject, TemplateAPIExports {
    private let service: TemplateService

    init(service: TemplateService) {
        self.service = service
    }

    func example() -> String {
        service.example()
    }
}
