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
            logger.info("\(pod!)")

            logger.info("sending message to pod.js")
            do {
                let response = try pod.send(["event": "swift-ping"])
                logger.info("pod.js responded: \(response ?? [:])")
            } catch {
                logger.error("Failed to send message: \(error)")
            }

            logger.info("waiting 1 second before exit")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.logger.info("exiting pod runner")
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
