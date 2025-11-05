import Foundation
import AppKit

func runHUDTests() throws {
    let htmlURL = try temporaryHTML("<html><body>hello</body></html>")

    var result: Result<Void, Error> = .failure(TestFailure(message: "HUD test did not run"))
    let deadline = Date().addingTimeInterval(2)

    DispatchQueue.main.async {
        let hud = HUD(htmlURL: htmlURL)

        guard hud.isVisible == false else {
            result = .failure(TestFailure(message: "HUD should start hidden"))
            return
        }

        hud.show()
        spinRunLoop(for: 0.2)
        guard hud.isVisible else {
            result = .failure(TestFailure(message: "HUD did not show"))
            return
        }

        hud.resize(to: CGSize(width: 400, height: 300))
        hud.move(to: CGPoint(x: 100, y: 100))
        hud.setTransparency(0.9)

        hud.hide()
        spinRunLoop(for: 0.1)
        guard hud.isVisible == false else {
            result = .failure(TestFailure(message: "HUD did not hide"))
            return
        }

        result = .success(())
    }

    while case .failure = result, Date() < deadline {
        spinRunLoop(for: 0.05)
    }

    switch result {
    case .success:
        return
    case .failure(let error):
        throw error
    }
}

private func temporaryHTML(_ html: String) throws -> URL {
    let directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let fileURL = directory.appendingPathComponent("index.html")
    try html.write(to: fileURL, atomically: true, encoding: .utf8)
    return fileURL
}
