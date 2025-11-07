import Foundation

func runTemplateAdapterTests() throws {
    // GIVEN the template adapter registered in JSRunner,
    let service = TemplateService()
    let runner = try JSRunner()
    runner.register([
        TemplateAdapter(service: service)
    ])

    // WHEN JavaScript invokes template.example(),
    let result = try runner.evaluate(script: "template.example();")

    // THEN the Swift service response is returned to JS.
    guard result?.toString() == service.example() else {
        throw TestFailure(message: "Unexpected result: \(String(describing: result))")
    }
}
