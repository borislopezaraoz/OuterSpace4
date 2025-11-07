// main.swift (HUD Sample)
// Lightweight demo app that spawns a single HUD window for manual testing.

import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    var hud: HUD!

    /// Create and show the sample HUD when the app boots.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let html = base.appendingPathComponent("Examples/HUD/sample.html")
        hud = HUD(htmlURL: html)
        print("Loaded \(hud!)")
        hud.show()
        // Delay message until WebKit finishes loading.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.hud.send([
                "title": "Message from Swift",
                "body": "Rendered by the embedded webpage."
            ])
        }
        // Terminate the sample app after 1 seconds.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            NSApp.terminate(nil)
        }
    }

    /// Ensure the HUD hides when the app terminates.
    func applicationWillTerminate(_ notification: Notification) {
        hud?.hide()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
