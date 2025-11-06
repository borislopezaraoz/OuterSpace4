// main.swift (Pod Runner)
// Launches an AppKit application that boots a pod and preloads its HUDs.

import Foundation
import AppKit

final class PodApp: NSObject, NSApplicationDelegate {
    private var pod: Pod?
    private let logger = LoggerService()

    /// Bootstraps the pod and reports discovered HUDs.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments
        let homeURL: URL
        if args.count > 1 {
            homeURL = URL(fileURLWithPath: args[1])
        } else {
            let current = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            homeURL = current.appendingPathComponent("Examples/Pods/Windows")
        }

        do {
            pod = try Pod(homeURL: homeURL)
            let names = pod?.hudNames.joined(separator: ", ") ?? "none"
            logger.log(level: .info, message: "Pod loaded HUDs: \(names)")
        } catch {
            logger.log(level: .error, message: "Failed to start pod: \(error)")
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
