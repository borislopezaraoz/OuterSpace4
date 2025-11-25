// HUD.swift
// Floating WebKit window that renders user-provided HTML overlays.

import AppKit
import Foundation
import WebKit

// MARK: - HUD

@MainActor
public final class HUD: NSObject {

    // MARK: Private state

    private let name: String
    private let log: Logger
    private let window: Window
    private let webView: WKWebView
    private let bridge: JSBridge
    private var isReady = false

    // MARK: Public API

    /// Configures the backing window and kicks off the HTML load.
    init(htmlURL: URL) {
        self.name = HUD.baseName(for: htmlURL)
        self.log = Logger(context: "HUD/\(self.name)")
        self.window = HUD.buildWindow()
        (self.webView, self.bridge) = HUD.buildWebView(htmlURL, self.name, self.window)
        super.init()
        self.window.delegate = self
        self.webView.navigationDelegate = self
        self.bridge.setOwner(self)
    }

    public override var description: String {
        "HUD(\(name))"
    }

    // MARK: Lifecycle

    func ready() {
        isReady = true
        log.info("Ready!")
    }

    /// Presents the HUD above other apps.
    func show() {
        window.orderFrontRegardless()
        NSApplication.shared.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    /// Hides the HUD window.
    func hide() {
        window.orderOut(nil)
    }

    /// Requests application termination. For testing only.
    func exit() {
        log.info("Exit requested; terminating app")
        NSApplication.shared.terminate(nil)
    }

    /// Animates the HUD to a new size.
    func resize(to size: CGSize) {
        var frame = window.frame
        frame.size = NSSize(width: size.width, height: size.height)
        window.setFrame(frame, display: true, animate: true)
    }

    /// Animates the HUD to a new origin.
    func move(to origin: CGPoint) {
        var frame = window.frame
        frame.origin = NSPoint(x: origin.x, y: origin.y)
        window.setFrame(frame, display: true, animate: true)
    }

    /// Updates the window transparency used for the HUD.
    func setTransparency(_ alpha: CGFloat) {
        window.alphaValue = alpha
    }

    /// Checks whether this HUD's identifier matches the provided name.
    func matches(name candidate: String) -> Bool {
        let normalized = HUD.normalizeCandidateName(candidate)
        return name.caseInsensitiveCompare(normalized) == .orderedSame
    }

    var isVisible: Bool {
        window.isVisible
    }

    /// Sends a JSON-compatible message to the underlying webpage.
    func send(_ message: [String: Any]) {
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

    private static func buildWindow() -> Window {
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
        window.alphaValue = 0.85

        let content = NSView(frame: frame)
        content.wantsLayer = true
        content.layer?.cornerRadius = 12
        content.layer?.masksToBounds = true
        window.contentView = content

        return window
    }

    private static func buildWebView(
        _ htmlURL: URL,
        _ name: String,
        _ window: Window
    ) -> (webView: WKWebView, bridge: JSBridge) {
        let userContentController = WKUserContentController()
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.userContentController = userContentController
        let bridge = JSBridge(name: name, controller: userContentController)

        let bounds = window.contentView?.bounds ?? window.frame
        let webView = WKWebView(frame: bounds, configuration: webConfiguration)
        webView.autoresizingMask = [.width, .height]
        window.contentView?.addSubview(webView)
        webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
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

        return "window.safelyHandleOuterSpaceMessage(\(json));"
    }

}

private extension HUD {
    static func baseName(for url: URL) -> String {
        url.deletingPathExtension().lastPathComponent
    }

    static func normalizeCandidateName(_ candidate: String) -> String {
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let fileName = (trimmed as NSString).lastPathComponent
        let base = (fileName as NSString).deletingPathExtension
        return base.isEmpty ? fileName : base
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
        // log.info("Loaded")
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        log.error("Failed navigation: \(error.localizedDescription)")
    }

    public func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        log.error("Provisional failure: \(error.localizedDescription)")
    }

    public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isReady = false
    }
}
