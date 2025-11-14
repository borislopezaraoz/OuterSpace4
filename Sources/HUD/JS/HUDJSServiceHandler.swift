// HUDJSServiceHandler.swift
// Protocol for routing HUD JavaScript messages to Swift services.

protocol HUDJSServiceHandler: AnyObject {
    var service: String { get }
    func handle(method: String, args: [String: Any])
}
