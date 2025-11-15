// HUDOuterSpaceScript.swift
// Loads the shared JavaScript helper injected into HUD webpages.

import Foundation

enum HUDOuterSpaceScript {
    static func load() -> String {
        let bundle = Bundle.main
        #if DEBUG
        let projectRoot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let path = projectRoot.appendingPathComponent("Resources/HUD/OuterSpace.js")
        return (try? String(contentsOf: path, encoding: .utf8)) ?? ""
        #else
        guard let url = bundle.url(forResource: "OuterSpace", withExtension: "js") else { return "" }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        #endif
    }
}
