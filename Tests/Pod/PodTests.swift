import Foundation

/// Validates that pods can send and receive messages using the test fixtures.
func runPodTests() throws {
    // GIVEN fixture pods on disk,
    let base = URL(fileURLWithPath: #file)
        .deletingLastPathComponent()

    var result: Result<Void, Error>?
    DispatchQueue.main.async {
        do {
            // WHEN the greeter pod handles a message,
            let greeterPod = try Pod(homeURL: base.appendingPathComponent("Fixtures/Greeter"))
            let response = try greeterPod.send(["name": "Earth"])
            // THEN the response contains the expected payload.
            guard response?["reply"] as? String == "hi Earth",
                  response?["length"] as? Int == 5 else {
                throw TestFailure(message: "Unexpected pod response: \(String(describing: response))")
            }

            // WHEN the async pod processes input,
            let asyncPod = try Pod(homeURL: base.appendingPathComponent("Fixtures/Async"))
            let asyncResponse = try asyncPod.send(["first": "one", "second": "two"])
            // THEN it returns the combined string result.
            guard asyncResponse?["combined"] as? String == "one-two" else {
                throw TestFailure(message: "Unexpected async pod response: \(String(describing: asyncResponse))")
            }

            result = .success(())
        } catch {
            result = .failure(error)
        }
    }

    let deadline = Date().addingTimeInterval(2)
    while result == nil && Date() < deadline {
        spinRunLoop(for: 0.05)
    }

    guard let outcome = result else {
        throw TestFailure(message: "Pod tests timed out")
    }

    try outcome.get()
}
