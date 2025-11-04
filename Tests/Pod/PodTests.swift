import Foundation

func runPodTests() throws {
    let fixtures = URL(fileURLWithPath: #file)
        .deletingLastPathComponent()
        .appendingPathComponent("Fixtures/Greeter")

    let pod = try Pod(homeURL: fixtures)

    let response = try pod.send(["name": "Earth"])
    guard response?["reply"] as? String == "hi Earth",
          response?["length"] as? Int == 5 else {
        throw TestFailure(message: "Unexpected pod response: \(String(describing: response))")
    }
}
