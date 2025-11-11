// HUDJSAPIProvider.swift
// Protocol used to describe groups of JavaScript functions exposed to HUD pages.

protocol HUDJSAPIProvider {
    func makeMappings() -> HUDJSAPI
}
