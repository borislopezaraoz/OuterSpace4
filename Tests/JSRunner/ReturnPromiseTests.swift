import Foundation

func runReturnPromiseTests() throws {
    // GIVEN a runner to evaluate promise-returning scripts,
    let runner = try JSRunner()

    // WHEN an async function resolves with an object,
    let promise = try runner.evaluate(script: """
    (async () => ({ message: 'hi', numbers: [1,2] }))();
    """)

    // THEN awaiting it yields the expected dictionary.
    guard let value = try awaitPromise(promise),
          let dict = value.toDictionary() as? [String: Any],
          dict["message"] as? String == "hi"
    else {
        throw TestFailure(message: "Promise did not resolve to expected object")
    }

    // WHEN an async function resolves to undefined,
    let undefinedPromise = try runner.evaluate(script: """
    (async () => {})();
    """)

    // THEN awaiting it yields nil/undefined in Swift.
    let resolvedUndefined = try awaitPromise(undefinedPromise)
    guard resolvedUndefined == nil || resolvedUndefined?.isUndefined == true else {
        throw TestFailure(message: "Expected nil/undefined from void promise")
    }
}
