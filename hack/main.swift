import Cocoa
import WebKit

class App: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var webView: WKWebView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let config = WKWebViewConfiguration()
        webView = WKWebView(frame: .zero, configuration: config)

        window = NSWindow(
            contentRect: NSMakeRect(200, 200, 600, 400),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false
        )
        window.contentView = webView
        window.makeKeyAndOrderFront(nil)

        let html = """
        <!DOCTYPE html>
        <html><body style=\"font-family:-apple-system; text-align:center;\">
        <h1>Hack JS</h1>
        <p id=\"result\">waiting...</p>
        <script>
        async function add(a, b) {
          const sum = a + b;
          const log = document.getElementById('result');
          log.textContent = 'Result: ' + sum;
          return sum;
        }
        </script>
        </body></html>
        """
        webView.loadHTMLString(html, baseURL: nil)
        webView.navigationDelegate = self
    }
}

extension App: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task {
            do {
                let result = try await webView.callAsyncJavaScript(
                    "return add(a, b);",
                    arguments: ["a": 10, "b": 32],
                    in: nil,
                    contentWorld: .page
                ) as Any
                print("Swift received:", result as Any)
            } catch {
                print("JS error:", error)
            }
        }
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.run()
