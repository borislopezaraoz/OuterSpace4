import AppKit
import Foundation

private let outerSpaceHomeEnv = "OUTERSPACE_HOME"
private let socketFilename = "OuterSpace.socket"
private let log = Logger(context: "App")

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var home: URL!
    private var huds: [String: HUD] = [:]
    private var readinessMonitor: DispatchSourceTimer?

    @MainActor
    func applicationDidFinishLaunching(_ notification: Notification) {
        log.info("Starting OuterSpace...")
        do {
            home = try Utils.directory(fromEnv: outerSpaceHomeEnv)
            log.info("home = \(home.path)")
            try startSocketServer()
            try reloadHUDs()
            startReadinessMonitor()
        } catch {
            log.error("Failed to start: \(error)")
            NSApp.terminate(nil)
        }
    }

    private func startSocketServer() throws {
        let socketURL = home.appendingPathComponent(socketFilename)
        try SocketServer.shared.start(path: socketURL.path) { [weak self] data in
            guard
                let self,
                let text = String(data: data, encoding: .utf8)
            else { return nil }
            return DispatchQueue.main.sync {
                self.handleSocketCommand(text).data(using: .utf8)
            }
        }
    }

    @MainActor
    private func handleSocketCommand(_ rawInput: String) -> String {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            log.warn("Socket command missing HUD name")
            return "ERR Missing HUD name\n"
        }
        // NOTE: Future socket commands (reload, broadcast, etc.) will go here.
        guard let target = huds[trimmed] else {
            log.warn("Socket target not found: \(trimmed)")
            return "ERR HUD \(trimmed) not found\n"
        }

        target.send(["event": "socket-activate", "hud": "\(target)"])
        log.info("Activated \(target)")
        return "OK Activated \(target)\n"
    }

    @MainActor
    private func reloadHUDs() throws {
        let hudFiles = try Utils.files(withExtension: "html", in: home)
        guard !hudFiles.isEmpty else {
            log.warn("No html files found in \(home.path)")
            huds.removeAll()
            return
        }
        huds = Dictionary(uniqueKeysWithValues: hudFiles.map { fileURL in
            let hud = HUD(htmlURL: fileURL)
            return (hud.name, hud)
        })
    }

    private func startReadinessMonitor() {
        guard readinessMonitor == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .background))
        timer.schedule(deadline: .now() + .seconds(5), repeating: .seconds(60))
        timer.setEventHandler { [weak self] in self?.reportSlowHUDs() }
        readinessMonitor = timer
        timer.resume()
    }

    private func reportSlowHUDs() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            for hud in self.huds.values where !hud.isReady {
                log.warn("\(hud) is not ready yet!")
            }
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
