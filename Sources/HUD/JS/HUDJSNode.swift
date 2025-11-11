// HUDJSNode.swift
// Describes the hierarchical JavaScript API exposed to HUD webpages.

import Foundation

enum HUDJSNode {
    case object([String: HUDJSNode])
    case handler((_ args: [Any]) -> Void)

    static func string(_ handler: @escaping (String) -> Void) -> HUDJSNode {
        .handler { args in
            guard let value = args.first as? String else { return }
            handler(value)
        }
    }
}

extension HUDJSNode {
    func flattened(prefix: [String] = []) -> [String: ([Any]) -> Void] {
        switch self {
        case .handler(let block):
            let key = prefix.joined(separator: ".")
            return [key: block]
        case .object(let entries):
            var result: [String: ([Any]) -> Void] = [:]
            for (key, node) in entries {
                result.merge(node.flattened(prefix: prefix + [key])) { _, new in new }
            }
            return result
        }
    }
}
