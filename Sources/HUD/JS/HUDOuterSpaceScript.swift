// HUDOuterSpaceScript.swift
// Loads the shared JavaScript helper injected into HUD webpages.

import Foundation

enum HUDOuterSpaceScript {
    static func load() -> String {
        #if DEBUG
        let thisFile = URL(fileURLWithPath: #filePath)
        let projectRoot = thisFile
            .deletingLastPathComponent() // JS directory
            .deletingLastPathComponent() // HUD
            .deletingLastPathComponent() // Sources
            .deletingLastPathComponent() // repo root
        let path = projectRoot.appendingPathComponent("Resources/HUD/OuterSpace.js")
        return (try? String(contentsOf: path, encoding: .utf8)) ?? defaultScript
        #else
        return defaultScript
        #endif
    }

    private static let defaultScript = """
    const send = (service, method, args = {}) => {
      const outerSpace = window.webkit?.messageHandlers?.OuterSpace;
      if (!outerSpace) throw new Error('OuterSpace bridge missing');
      outerSpace.postMessage({ service, method, args });
    };

    window.log = {};
    ['debug', 'info', 'warn', 'error'].forEach((level) => {
      window.log[level] = (message) => {
        send('log', level, { message });
      };
    });
    """
}
