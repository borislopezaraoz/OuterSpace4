import AppKit
import Foundation

private let outerSpaceHomeEnv = "OUTERSPACE_HOME"
private let socketFilename = "OuterSpace.socket"

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var huds: [String: HUD] = [:]
    private var socketServer: UnixSocketServer?
    private var homeDirectory: URL?
    private let log = Logger(context: "App")

    @MainActor
    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let home = try Utils.directory(fromEnv: outerSpaceHomeEnv)
            homeDirectory = home
            log.info("Starting OuterSpace (home: \(home.path))")
            try startSocketServer(home: home)
            try reloadHUDs(home: home)
            log.info("OuterSpace ready with \(huds.count) HUD(s)")
        } catch {
            log.error("OuterSpace failed to start: \(error)")
            NSApp.terminate(nil)
        }
    }

    private func startSocketServer(home: URL) throws {
        let socketURL = home.appendingPathComponent(socketFilename)
        let server = UnixSocketServer(path: socketURL.path) { [weak self] data in
            guard
                let self,
                let text = String(data: data, encoding: .utf8)
            else { return nil }
            return DispatchQueue.main.sync {
                self.handleSocketCommand(text).data(using: .utf8)
            }
        }
        try server.start()
        socketServer = server
        log.info("Socket listening at \(socketURL.path)")
    }

    @MainActor
    private func handleSocketCommand(_ rawInput: String) -> String {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            log.warn("Socket command missing HUD name")
            return "ERR Missing HUD name\n"
        }
        guard let target = huds[trimmed] else {
            log.warn("Socket target not found: \(trimmed)")
            return "ERR HUD \(trimmed) not found\n"
        }

        target.send(["event": "socket-activate", "hud": "\(target)"])
        log.info("Activated \(target)")
        return "OK Activated \(target)\n"
    }

    @MainActor
    private func reloadHUDs(home: URL) throws {
        let entries = try FileManager.default.contentsOfDirectory(
            at: home,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        let hudFiles = entries
            .filter { $0.pathExtension.lowercased() == "html" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }

        guard !hudFiles.isEmpty else {
            log.warn("No HUDs found in \(home.path)")
            huds.removeAll()
            return
        }

        huds = Dictionary(uniqueKeysWithValues: hudFiles.map { fileURL in
            let hud = HUD(htmlURL: fileURL)
            return (hud.name, hud)
        })
        log.info("Loaded \(huds.count) HUD(s)")
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
