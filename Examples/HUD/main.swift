import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    var hud: HUD?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let html = base.appendingPathComponent("Examples/HUD/sample.html")
        hud = HUD(htmlURL: html)
        hud?.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        hud?.hide()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
