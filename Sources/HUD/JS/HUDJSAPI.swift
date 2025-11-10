// HUDJSAPI.swift
// Describes the JavaScript surface exposed to HUD webpages.

import Foundation

typealias HUDJSAPI = [String: HUDJSFunction]

struct HUDJSFunction {
    let invoke: ([Any]) -> Void
}

extension HUDJSFunction {
    static func firstString(_ body: @escaping (String) -> Void) -> HUDJSFunction {
        HUDJSFunction { args in
            guard let message = args.first as? String else { return }
            body(message)
        }
    }

    static func passthrough(_ body: @escaping ([Any]) -> Void) -> HUDJSFunction {
        HUDJSFunction { args in body(args) }
    }
}
