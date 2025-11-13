// HUDJSAdapter.swift
// Protocol for components that expose Swift functionality to HUD JavaScript contexts.

import WebKit

protocol HUDJSAdapter: AnyObject {
    func install(on controller: WKUserContentController)
}
