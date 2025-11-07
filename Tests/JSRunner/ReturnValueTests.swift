import Foundation

func runReturnValueTests() throws {
    // GIVEN a fresh JSRunner instance,
    let runner = try JSRunner()

    // WHEN evaluating a script that returns a string,
    var value = try runner.evaluate(script: "'hello';")
    // THEN the Swift wrapper exposes that string.
    guard value?.toString() == "hello" else {
        throw TestFailure(message: "Expected 'hello', got \(String(describing: value?.toString()))")
    }

    // WHEN evaluating a script that returns an object,
    value = try runner.evaluate(script: "({ answer: 42, data: [1,2,3] });")
    // THEN the dictionary contains the expected fields.
    guard let dict = value?.toDictionary() as? [String: Any],
          dict["answer"] as? Int == 42 else {
        throw TestFailure(message: "Unexpected object result: \(String(describing: value?.toDictionary()))")
    }

    // WHEN a script evaluates to undefined,
    value = try runner.evaluate(script: "void 0;")
    // THEN the Swift wrapper returns nil.
    guard value == nil || value?.isUndefined == true else {
        throw TestFailure(message: "Expected undefined result")
    }

    // WHEN a script returns null,
    value = try runner.evaluate(script: "null;")
    // THEN the wrapper reports isNull.
    guard value?.isNull == true else {
        throw TestFailure(message: "Expected null result")
    }
}
