import Foundation

func runTemplateAdapterTests() throws {
    let service = TemplateService()
    let runner = try JSRunner()
    runner.register([
        TemplateAdapter(service: service)
    ])

    let result = try runner.evaluate(script: "template.example();")
    guard result?.toString() == service.example() else {
        throw TestFailure(message: "Unexpected result: \(String(describing: result))")
    }
}
