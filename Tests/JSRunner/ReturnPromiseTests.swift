import Foundation

func runReturnPromiseTests() throws {
    let runner = try JSRunner()

    let promise = try runner.evaluate(script: """
    (async () => ({ message: 'hi', numbers: [1,2] }))();
    """)

    guard let value = try awaitPromise(promise),
          let dict = value.toDictionary() as? [String: Any],
          dict["message"] as? String == "hi"
    else {
        throw TestFailure(message: "Promise did not resolve to expected object")
    }

    // Promise resolving to undefined should yield nil
    let undefinedPromise = try runner.evaluate(script: """
    (async () => {})();
    """)

    let resolvedUndefined = try awaitPromise(undefinedPromise)
    guard resolvedUndefined == nil || resolvedUndefined?.isUndefined == true else {
        throw TestFailure(message: "Expected nil/undefined from void promise")
    }
}
