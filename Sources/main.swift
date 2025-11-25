import AppKit
import Foundation

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var huds: [HUD] = []
    private var socketServer: UnixSocketServer?
    private var hudHome: URL?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let home = try Self.resolveHUDHome()
            hudHome = home
            let hudHTML = try Self.discoverHUDs(in: home)
            guard !hudHTML.isEmpty else {
                print("No HUDs found in \(home.path)")
                NSApp.terminate(nil)
                return
            }

            huds = hudHTML.map { HUD(htmlURL: $0) }

            sendBootMessages()
            startSocketServer()
        } catch {
            fputs("HUD failed: \(error)\n", stderr)
            NSApp.terminate(nil)
        }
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

    private func startSocketServer() {
        guard let home = hudHome else {
            fputs("Socket server cannot start without OUTERSPACE_HOME\n", stderr)
            return
        }
        let socketURL = home.appendingPathComponent("outerspace.sock")
        let server = UnixSocketServer(path: socketURL.path) { [weak self] data in
            guard
                let self,
                let text = String(data: data, encoding: .utf8)
            else { return nil }
            let response = self.handleSocketCommand(text)
            return response.data(using: .utf8)
        }
        do {
            try server.start()
            print("Socket server listening at \(socketURL.path)")
            socketServer = server
        } catch {
            fputs("Socket server failed: \(error)\n", stderr)
        }
    }

    private func handleSocketCommand(_ rawInput: String) -> String {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return "ERR Missing HUD name\n"
        }
        guard let target = huds.first(where: { $0.matches(name: trimmed) }) else {
            return "ERR HUD \(trimmed) not found\n"
        }

        target.send(["event": "socket-activate", "hud": "\(target)"])
        return "OK Activated \(target)\n"
    }

    private static func resolveHUDHome() throws -> URL {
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
