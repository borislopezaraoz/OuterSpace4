// PromiseFactory.swift
// Builds JavaScript promises by wiring Swift closures into JSContext constructors.

import Foundation
import JavaScriptCore

/// Utility for creating real JavaScript `Promise` objects from Swift closures.
/// Callers supply the asynchronous work, and the factory handles resolving or
/// rejecting on the main thread so JavaScriptCore stays happy.
enum PromiseFactory {
    /// Creates a JS promise and schedules resolve/reject handlers on the main queue.
    static func make(in context: JSContext,
                     work: @escaping (_ resolve: @escaping (Any?) -> Void,
                                      _ reject: @escaping (Any?) -> Void) -> Void) -> JSValue {
        guard let constructor = context.objectForKeyedSubscript("Promise") else {
            return JSValue(undefinedIn: context)
        }

        let executor: @convention(block) (JSValue, JSValue) -> Void = { resolveFunc, rejectFunc in
            work({ value in
                DispatchQueue.main.async {
                    let wrapped = value ?? JSValue(undefinedIn: context) as Any
                    resolveFunc.call(withArguments: [wrapped])
                }
            }, { error in
                DispatchQueue.main.async {
                    let wrapped = error ?? JSValue(undefinedIn: context) as Any
                    rejectFunc.call(withArguments: [wrapped])
                }
            })
        }

        return constructor.construct(withArguments: [executor]) ?? JSValue(undefinedIn: context)
    }
}
