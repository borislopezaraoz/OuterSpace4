// main.swift (Pod Runner)
// Launches an AppKit application that boots a pod and preloads its HUDs.

import Foundation
import AppKit

final class PodApp: NSObject, NSApplicationDelegate {
    private var pod: Pod!
    private let logger = LoggerService(context: "PodApp")

    /// Bootstraps the pod and reports discovered HUDs.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let current = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let homeURL = current.appendingPathComponent("Examples/Pods/Windows")

        do {
            pod = try Pod(homeURL: homeURL)
            pod.onScriptMessage = { [weak self] message in
                self?.logger.info("Script -> Pod message: \(message)")
            }
            logger.info("\(pod!)")

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                NSApp.terminate(nil)
            }
        } catch {
            logger.error("Failed to start pod: \(error)")
            NSApplication.shared.terminate(nil)
        }
    }

    /// Close the helper app once all HUD windows are gone.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

let app = NSApplication.shared
let delegate = PodApp()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
