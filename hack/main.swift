import AppKit
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate {
    private var window: NSWindow?
    private var webView: WKWebView?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: 240),
                              styleMask: [.titled, .closable, .miniaturizable],
                              backing: .buffered,
                              defer: false)
        window.title = "Hack"
        window.center()

        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: window.contentView!.bounds, configuration: configuration)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        window.contentView?.addSubview(webView)

        self.window = window
        self.webView = webView
        window.makeKeyAndOrderFront(nil)

        let html = """
        <!doctype html>
        <html>
          <body style=\"font-family:-apple-system; text-align:center;\">
            <h1>Hack JS</h1>
            <p id=\"log\">waiting...</p>
            <script>
              window.receiveMessageFromSwift = function(message) {
                const log = document.getElementById('log');
                log.textContent = 'Received: ' + JSON.stringify(message);
                return { echoed: message.text };
              }
            </script>
          </body>
        </html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            do {
                let payload: [String: Any] = ["text": "Hello from Swift"]
                if let result = try await webView.callAsyncJavaScript(
                    "window.receiveMessageFromSwift(arguments.message)",
                    arguments: ["message": payload],
                    in: nil,
                    contentWorld: .page
                ) as? [String: Any] {
                    print("JS result: \(result)")
                }
            } catch {
                print("JS call failed: \(error)")
            }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
