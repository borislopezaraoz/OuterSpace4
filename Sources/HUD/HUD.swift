// HUD.swift
// Floating WebKit window that renders pod-provided HTML overlays.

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
    private let logger: LoggerService
    private let jsBridge: HUDJSBridge
    private var isContentLoaded = false

    // MARK: Public API

    /// Configures the backing window and kicks off the HTML load.
    public init(configuration: Configuration) {
        self.configuration = configuration
        self.name = configuration.htmlURL.lastPathComponent
        self.logger = LoggerService(context: "HUD/\(self.name)")
        self.jsBridge = HUDJSBridge(hudName: self.name)

        let userContentController = WKUserContentController()
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.userContentController = userContentController

        let (window, webView) = HUD.makeWindow(configuration: webConfiguration)
        self.window = window
        self.webView = webView

        jsBridge.install(on: userContentController)
        super.init()

        userContentController.addUserScript(makeOuterSpaceScript())
        window.delegate = self
        webView.navigationDelegate = self
        setTransparency(configuration.transparency)
        loadHTML(at: configuration.htmlURL)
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
            logger.error("HUD received a non JSON-serializable message.")
            return
        }

        guard isContentLoaded else {
            logger.warn("HUD dropped message because the page is still loading.")
            return
        }

        deliver(message)
    }

    // MARK: - Private helpers

    private func makeOuterSpaceScript() -> WKUserScript {
        let env = ProcessInfo.processInfo.environment
        guard let path = env["HUD_OUTERSPACE_JS"] else {
            fatalError("HUD_OUTERSPACE_JS is not set; cannot inject OuterSpace.js")
        }

        let url = URL(fileURLWithPath: path)
        let source: String
        do {
            source = try String(contentsOf: url, encoding: .utf8)
        } catch {
            fatalError("Failed to read HUD_OUTERSPACE_JS at \(path): \(error)")
        }

        return WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }

    private static func makeWindow(configuration: WKWebViewConfiguration) -> (Window, WKWebView) {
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

        let content = NSView(frame: frame)
        content.wantsLayer = true
        content.layer?.cornerRadius = 12
        content.layer?.masksToBounds = true
        window.contentView = content

        let webView = WKWebView(frame: content.bounds, configuration: configuration)
        webView.autoresizingMask = [.width, .height]
        content.addSubview(webView)

        return (window, webView)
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

    private func loadHTML(at url: URL) {
        isContentLoaded = false
        let access = url.deletingLastPathComponent().deletingLastPathComponent()
        webView.loadFileURL(url, allowingReadAccessTo: access)
    }

    private func deliver(_ message: [String: Any]) {
        do {
            let script = try makeDeliveryScript(for: message)
            // Forward the payload to the webpage handler; JS errors surface via `error`.
            webView.evaluateJavaScript(script) { _, error in
                if let error {
                    self.logger.error("HUD message delivery failed: \(error.localizedDescription)")
                }
            }
        } catch {
            logger.error("Failed to construct HUD message script: \(error.localizedDescription)")
        }
    }

    private func makeDeliveryScript(for message: [String: Any]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: message, options: [])
        guard let json = String(data: data, encoding: .utf8) else {
            throw MessageError.encodingFailed
        }

        return "window.handleHUDMessage(\(json));"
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
        logger.info("loaded \(configuration.htmlURL)")
        isContentLoaded = true
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        logger.error("HUD failed navigation: \(error.localizedDescription)")
    }

    public func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        logger.error("HUD provisional failure: \(error.localizedDescription)")
    }

    public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isContentLoaded = false
    }
}
