import Foundation

func runReturnValueTests() throws {
    let runner = try JSRunner()

    // Test plain string return
    var value = try runner.evaluate(script: "'hello';")
    guard value?.toString() == "hello" else {
        throw TestFailure(message: "Expected 'hello', got \(String(describing: value?.toString()))")
    }

    // Test object return
    value = try runner.evaluate(script: "({ answer: 42, data: [1,2,3] });")
    guard let dict = value?.toDictionary() as? [String: Any],
          dict["answer"] as? Int == 42 else {
        throw TestFailure(message: "Unexpected object result: \(String(describing: value?.toDictionary()))")
    }

    // Test undefined return
    value = try runner.evaluate(script: "void 0;")
    guard value == nil || value?.isUndefined == true else {
        throw TestFailure(message: "Expected undefined result")
    }

    // Test null return
    value = try runner.evaluate(script: "null;")
    guard value?.isNull == true else {
        throw TestFailure(message: "Expected null result")
    }
}
