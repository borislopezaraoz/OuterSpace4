// main.swift (HUD Sample)
// Lightweight demo app that spawns a single HUD window for manual testing.

import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    var hud: HUD?

    /// Create and show the sample HUD when the app boots.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let html = base.appendingPathComponent("Examples/HUD/sample.html")
        do {
            hud = try HUD(htmlURL: html)
            hud?.show()
            hud?.send([
                "title": "Message from Swift",
                "body": "Rendered by the embedded webpage."
            ])
        } catch {
            print("HUD failed: \(error)")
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
