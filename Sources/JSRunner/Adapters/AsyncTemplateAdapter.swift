import Foundation
import JavaScriptCore

/// Template for Promise-based adapters. Mirrors `AsyncTemplateService` and
/// returns real JavaScript promises so callers can use `await` / `Promise.all`.
public struct AsyncTemplateAdapter: JavaScriptAdapter {
    private let namespace: NSString
    private let service: AsyncTemplateService

    public init(namespace: String = "asyncTemplate",
                service: AsyncTemplateService = AsyncTemplateService()) {
        self.namespace = namespace as NSString
        self.service = service
    }

    public func register(in context: JSContext) {
        let api = AsyncTemplateAPI(context: context, service: service)
        context.setObject(api, forKeyedSubscript: namespace)
    }
}

@objc protocol AsyncTemplateAPIExports: JSExport {
    func runAll(_ inputs: [String]) -> JSValue
}

private final class AsyncTemplateAPI: NSObject, AsyncTemplateAPIExports {
    private let context: JSContext
    private let service: AsyncTemplateService

    init(context: JSContext, service: AsyncTemplateService) {
        self.context = context
        self.service = service
    }

    func runAll(_ inputs: [String]) -> JSValue {
        return PromiseFactory.make(in: context) { resolve, reject in
            self.service.runAll(inputs) { result in
                switch result {
                case .success(let values):
                    resolve(values)
                case .failure(let error):
                    reject("\(error)")
                }
            }
        }
    }
}
