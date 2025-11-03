import Foundation

func runAsyncTemplateAdapterTests() throws {
    let runner = try JSRunner()
    runner.register([
        AsyncTemplateAdapter(service: StubAsyncProcessor())
    ])

    let promise = try runner.evaluate(script: """
    (async () => {
        const [one, two] = await Promise.all([
            asyncTemplate.process('one'),
            asyncTemplate.process('two')
        ]);
        return [one, two];
    })();
    """)

    guard let resolved = try awaitPromise(promise),
          let array = resolved.toArray() as? [String],
          array == ["async-one", "async-two"] else {
        throw TestFailure(message: "Unexpected asyncTemplate result")
    }
}

private final class StubAsyncProcessor: AsyncProcessing {
    func process(_ input: String) throws -> String {
        "async-\(input)"
    }
}
