// HUD.swift
// Floating WebKit window that renders user-provided HTML overlays.

import AppKit
import Foundation
import WebKit

// MARK: - HUD

@MainActor
public final class HUD: NSObject {
    public struct Configuration {
        public var htmlURL: URL
        public var transparency: CGFloat = 0.95

        public init(htmlURL: URL) {
            self.htmlURL = htmlURL
        }
    }

    // MARK: Private state

    private let name: String
    private let window: Window
    private let webView: WKWebView
    private let configuration: Configuration
    private let log: LoggerService
    private let bridge: JSBridge
    private var isReady = false

    // MARK: Public API

    /// Configures the backing window and kicks off the HTML load.
    public init(configuration: Configuration) {
        self.configuration = configuration
        self.name = configuration.htmlURL.lastPathComponent
        self.log = LoggerService(context: "HUD/\(self.name)")
        self.window = HUD.buildWindow(configuration: configuration)
        let components = HUD.buildWebView(
            configuration: configuration,
            window: self.window
        )
        self.webView = components.webView
        self.bridge = components.bridge
        super.init()
        self.window.delegate = self
        self.webView.navigationDelegate = self
        components.bridge.delegate = self
    }

    /// Convenience initializer for a single HTML file.
    public convenience init(htmlURL: URL) {
        self.init(configuration: Configuration(htmlURL: htmlURL))
    }

    public override var description: String {
        "HUD(\(name))"
    }

    // MARK: Lifecycle

    /// Presents the HUD above other apps.
    public func show() {
        window.orderFrontRegardless()
        NSApplication.shared.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    /// Hides the HUD window.
    public func hide() {
        window.orderOut(nil)
    }

    /// Animates the HUD to a new size.
    public func resize(to size: CGSize) {
        var frame = window.frame
        frame.size = NSSize(width: size.width, height: size.height)
        window.setFrame(frame, display: true, animate: true)
    }

    /// Animates the HUD to a new origin.
    public func move(to origin: CGPoint) {
        var frame = window.frame
        frame.origin = NSPoint(x: origin.x, y: origin.y)
        window.setFrame(frame, display: true, animate: true)
    }

    /// Updates the window transparency used for the HUD.
    public func setTransparency(_ alpha: CGFloat) {
        window.alphaValue = alpha
    }

    public var isVisible: Bool {
        window.isVisible
    }

    /// Sends a JSON-compatible message to the underlying webpage.
    public func send(_ message: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(message) else {
            log.error("HUD received a non JSON-serializable message.")
            return
        }

        guard isReady else {
            log.warn("HUD dropped message because the page is not ready.")
            return
        }

        deliver(message)
    }

    // MARK: - Private helpers

    private static func buildWindow(configuration: Configuration) -> Window {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let frame: NSRect
        if let screen = screen {
            let width = screen.frame.width / 2
            let height = screen.frame.height / 2
            let originX = screen.frame.midX - width / 2
            let originY = screen.frame.midY - height / 2
            frame = NSRect(x: originX, y: originY, width: width, height: height)
        } else {
            frame = NSRect(x: 0, y: 0, width: 600, height: 400)
        }

        let window = Window(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.backgroundColor = .clear
        window.isOpaque = false
        window.level = .floating
        window.hasShadow = true
        window.ignoresMouseEvents = false
        window.collectionBehavior = [.transient, .fullScreenAuxiliary]
        window.alphaValue = configuration.transparency

        let content = NSView(frame: frame)
        content.wantsLayer = true
        content.layer?.cornerRadius = 12
        content.layer?.masksToBounds = true
        window.contentView = content

        return window
    }

    private static func buildWebView(
        configuration: Configuration,
        window: Window
    ) -> (webView: WKWebView, bridge: JSBridge) {

        let userContentController = WKUserContentController()
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.userContentController = userContentController
        let bridge = JSBridge(hudName: configuration.htmlURL.lastPathComponent, controller: userContentController)

        let bounds = window.contentView?.bounds ?? window.frame
        let webView = WKWebView(frame: bounds, configuration: webConfiguration)
        webView.autoresizingMask = [.width, .height]
        window.contentView?.addSubview(webView)
        let access = configuration.htmlURL.deletingLastPathComponent().deletingLastPathComponent()
        webView.loadFileURL(configuration.htmlURL, allowingReadAccessTo: access)
        return (webView, bridge)
    }

    private final class Window: NSWindow {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { true }
    }

    // MARK: - Message delivery

    private enum MessageError: LocalizedError {
        case encodingFailed

        var errorDescription: String? {
            "message is not UTF-8 encodable"
        }
    }

    private func deliver(_ message: [String: Any]) {
        do {
            let script = try makeDeliveryScript(for: message)
            // Forward the payload to the webpage handler; JS errors surface via `error`.
            webView.evaluateJavaScript(script) { _, error in
                if let error {
                    self.log.error("HUD message delivery failed: \(error.localizedDescription)")
                }
            }
        } catch {
            log.error("Failed to construct HUD message script: \(error.localizedDescription)")
        }
    }

    private func makeDeliveryScript(for message: [String: Any]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: message, options: [])
        guard let json = String(data: data, encoding: .utf8) else {
            throw MessageError.encodingFailed
        }

        return "window.handleOuterSpaceMessage(\(json));"
    }

}

// MARK: - Delegates

extension HUD: NSWindowDelegate {
    public func windowDidResignKey(_ notification: Notification) {
        hide()
    }
}

extension HUD: WKNavigationDelegate {
    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        log.info("loaded \(configuration.htmlURL)")
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        log.error("HUD failed navigation: \(error.localizedDescription)")
    }

    public func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        log.error("HUD provisional failure: \(error.localizedDescription)")
    }

    public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isReady = false
    }
}

extension HUD: JSBridgeDelegate {
    func jsBridgeDidBecomeReady(_ bridge: JSBridge) {
        isReady = true
        log.info("HUD ready: \(configuration.htmlURL.lastPathComponent)")
    }
}
