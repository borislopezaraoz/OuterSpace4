import Foundation
import JavaScriptCore

/// Copy-friendly adapter that demonstrates the preferred layout:
/// keep all business logic inside a dedicated service (`TemplateService`)
/// and let the adapter focus purely on wiring that service into JavaScript.
public struct TemplateAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let service: TemplateService

    public init(namespace: String = "template",
                service: TemplateService = TemplateService()) {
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
