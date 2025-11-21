import AppKit
import Foundation

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var huds: [HUD] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let home = try Self.resolvePodsHome()
            let hudHTML = try Self.discoverHUDs(in: home)
            guard !hudHTML.isEmpty else {
                print("No HUDs found in \(home.path)")
                NSApp.terminate(nil)
                return
            }

            huds = hudHTML.map { HUD(htmlURL: $0) }
            huds.forEach { hud in
                print("Loaded \(hud)")
                hud.show()
            }

            sendBootMessages()
            scheduleAutoExit()
        } catch {
            fputs("HUD failed: \(error)\n", stderr)
            NSApp.terminate(nil)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        huds.forEach { $0.hide() }
    }

    private func sendBootMessages() {
        guard !huds.isEmpty else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self else { return }
            for hud in huds {
                hud.send(["event": "from-swift", "hud": "\(hud)"])
            }
        }
    }

    private func scheduleAutoExit() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            NSApp.terminate(nil)
        }
    }

    private static func resolvePodsHome() throws -> URL {
        guard let path = ProcessInfo.processInfo.environment["OUTERSPACE_HOME"], !path.isEmpty else {
            throw RunnerError.missingHome
        }
        let url = URL(fileURLWithPath: path, isDirectory: true)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw RunnerError.invalidHome(url.path)
        }
        return url
    }

    private static func discoverHUDs(in home: URL) throws -> [URL] {
        let entries = try FileManager.default.contentsOfDirectory(
            at: home,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        return entries
            .filter { $0.pathExtension.lowercased() == "html" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}

private enum RunnerError: LocalizedError {
    case missingHome
    case invalidHome(String)

    var errorDescription: String? {
        switch self {
        case .missingHome:
            return "OUTERSPACE_HOME is not set."
        case .invalidHome(let path):
            return "OUTERSPACE_HOME does not point to a directory: \(path)"
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
