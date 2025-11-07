import Foundation

func runCommandRunnerAdapterTests() throws {
    // GIVEN the command runner adapter backed by a stub executor,
    let stub = StubCommandExecutor()
    let runner = try JSRunner()
    runner.register([
        CommandRunnerAdapter(service: stub)
    ])

    let promise = try runner.evaluate(script: """
    (async () => {
        const results = await Promise.all([
            cmd.run('first command'),
            cmd.run('second command')
        ]);
        return results.map(r => r.output);
    })();
    """)

    // WHEN JS runs commands concurrently via cmd.run,
    guard let resolved = try awaitPromise(promise),
          let outputs = resolved.toArray() as? [String] else {
        throw TestFailure(message: "Unexpected outputs")
    }

    // THEN the responses contain both command outputs (order independent).
    let expectedOutputs = ["echoed: first command", "echoed: second command"]
    guard outputs.sorted() == expectedOutputs.sorted() else {
        throw TestFailure(message: "Unexpected outputs: \(outputs)")
    }

    // AND the stub records both commands.
    let expectedCommands = ["first command", "second command"]
    guard stub.commands.sorted() == expectedCommands.sorted() else {
        throw TestFailure(message: "Command list mismatch: \(stub.commands)")
    }
}

private final class StubCommandExecutor: CommandExecuting {
    var commands: [String] = []

    func run(_ command: String) throws -> CommandRunnerResult {
        commands.append(command)
        return CommandRunnerResult(output: "echoed: \(command)", exitCode: 0)
    }
}
