// HUD.swift
// Defines the floating WebKit window used by pods and standalone utilities.

import AppKit
import Foundation
import WebKit

@MainActor
public final class HUD: NSObject, NSWindowDelegate, WKNavigationDelegate {
    private enum MessageError: LocalizedError {
        case encodingFailed
        case handlerEncodingFailed

        var errorDescription: String? {
            switch self {
            case .encodingFailed:
                return "message is not UTF-8 encodable"
            case .handlerEncodingFailed:
                return "handler name is not UTF-8 encodable"
            }
        }
    }

    public struct Configuration {
        public var htmlURL: URL
        public var transparency: CGFloat = 0.95
        public var messageHandler: String = "handleHUDMessage"

        public init(htmlURL: URL, messageHandler: String = "handleHUDMessage") {
            self.htmlURL = htmlURL
            self.messageHandler = messageHandler
        }
    }

    private final class Window: NSWindow {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { true }
    }

    private let window: Window
    private let webView: WKWebView
    private let configuration: Configuration
    private let logger = LoggerService()
    private var isContentLoaded = false
    private var pendingMessages: [[String: Any]] = []

    /// Configures the backing window and kicks off the HTML load.
    public init(configuration: Configuration) {
        self.configuration = configuration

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

        window = Window(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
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

        webView = WKWebView(frame: content.bounds)
        webView.autoresizingMask = [.width, .height]
        content.addSubview(webView)

        super.init()
        window.delegate = self
        webView.navigationDelegate = self
        setTransparency(configuration.transparency)
        loadHTML(at: configuration.htmlURL)
    }

    /// Convenience initializer for a single HTML file.
    public convenience init(htmlURL: URL) {
        self.init(configuration: Configuration(htmlURL: htmlURL))
    }

    /// Loads the HTML file into the embedded WebKit view.
    private func loadHTML(at url: URL) {
        isContentLoaded = false
        let access = url.deletingLastPathComponent()
        webView.loadFileURL(url, allowingReadAccessTo: access)
    }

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
            logger.log(level: .error, message: "HUD received a non JSON-serializable message.")
            return
        }

        if isContentLoaded {
            deliver(message)
        } else {
            pendingMessages.append(message)
        }
    }

    private func deliver(_ message: [String: Any]) {
        do {
            let script = try makeDeliveryScript(for: message)
            webView.evaluateJavaScript(script) { result, error in
                if let error {
                    self.logger.log(
                        level: .error,
                        message: "HUD message delivery failed: \(error.localizedDescription)"
                    )
                } else if let delivered = result as? Bool, delivered == false {
                    self.logger.log(
                        level: .warn,
                        message: "HUD handler \"\(self.configuration.messageHandler)\" is missing in webpage."
                    )
                }
            }
        } catch {
            logger.log(level: .error, message: "Failed to construct HUD message script: \(error.localizedDescription)")
            return
        }
    }

    private func makeDeliveryScript(for message: [String: Any]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: message, options: [])
        guard let json = String(data: data, encoding: .utf8) else {
            throw MessageError.encodingFailed
        }

        let handlerData = try JSONEncoder().encode(configuration.messageHandler)
        guard let handler = String(data: handlerData, encoding: .utf8) else {
            throw MessageError.handlerEncodingFailed
        }

        return """
        (function () {
            const handlerName = \(handler);
            const keys = handlerName.split('.');
            let target = window;
            for (const key of keys) {
                if (target == null) { return false; }
                target = target[key];
            }
            if (typeof target === 'function') {
                target(\(json));
                return true;
            }
            return false;
        })();
        """
    }

    private func flushPendingMessages() {
        guard !pendingMessages.isEmpty else { return }
        pendingMessages.forEach { deliver($0) }
        pendingMessages.removeAll()
    }

    // MARK: - NSWindowDelegate

    /// Hide the HUD whenever it loses key status.
    public func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    // MARK: - WKNavigationDelegate

    /// Report successful loads for debugging.
    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        logger.log(level: .info, message: "HUD loaded HTML")
        isContentLoaded = true
        flushPendingMessages()
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let message = "HUD failed navigation: \(error.localizedDescription)"
        logger.log(level: .error, message: message)
    }

    public func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        let message = "HUD provisional failure: \(error.localizedDescription)"
        logger.log(level: .error, message: message)
    }

    public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isContentLoaded = false
    }
}
