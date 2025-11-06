import Foundation

func runPodTests() throws {
    var result: Result<Void, Error> = .failure(TestFailure(message: "Pod tests did not run"))
    let group = DispatchGroup()
    group.enter()

    DispatchQueue.main.async {
        do {
            let base = URL(fileURLWithPath: #file)
                .deletingLastPathComponent()

            let greeterPod = try Pod(homeURL: base.appendingPathComponent("Fixtures/Greeter"))
            let response = try greeterPod.send(["name": "Earth"])
            guard response?["reply"] as? String == "hi Earth",
                  response?["length"] as? Int == 5 else {
                throw TestFailure(message: "Unexpected pod response: \(String(describing: response))")
            }

            let asyncPod = try Pod(homeURL: base.appendingPathComponent("Fixtures/Async"))
            let asyncResponse = try asyncPod.send(["first": "one", "second": "two"])
            guard asyncResponse?["combined"] as? String == "one-two" else {
                throw TestFailure(message: "Unexpected async pod response: \(String(describing: asyncResponse))")
            }

            result = .success(())
        } catch {
            result = .failure(error)
        }
        group.leave()
    }

    group.wait()
    try result.get()
}
