import Foundation

func runCommandRunnerAdapterTests() throws {
    let stub = StubCommandExecutor()
    let runner = try JSRunner()
    runner.register([
        CommandRunnerAdapter(service: stub)
    ])

    let promise = try runner.evaluate(script: """
    (async () => {
        const results = await Promise.all([
            commandRunner.run('first command'),
            commandRunner.run('second command')
        ]);
        return results.map(r => r.output);
    })();
    """)

    guard let resolved = try awaitPromise(promise),
          let outputs = resolved.toArray() as? [String],
          outputs == ["echoed: first command", "echoed: second command"] else {
        throw TestFailure(message: "Unexpected outputs")
    }

    guard stub.commands == ["first command", "second command"] else {
        throw TestFailure(message: "Command list mismatch: \(stub.commands)")
    }

    let syncValue = try runner.evaluate(script: "commandRunner.runSync('third command');")
    guard let dict = syncValue?.toDictionary() as? [String: Any],
          dict["output"] as? String == "echoed: third command"
    else {
        throw TestFailure(message: "runSync did not return expected result")
    }

    guard stub.commands == ["first command", "second command", "third command"] else {
        throw TestFailure(message: "runSync command not recorded")
    }
}

private final class StubCommandExecutor: CommandExecuting {
    var commands: [String] = []

    func run(_ command: String) throws -> CommandRunnerResult {
        commands.append(command)
        return CommandRunnerResult(output: "echoed: \(command)", exitCode: 0)
    }
}
