# RunJS

Minimal Swift + JavaScriptCore harness that evaluates JavaScript files, exposes Swift functions to JavaScript, and keeps the Swift ⇄ JS boundary explicit via tiny “adapter” types.

## Layout

- `Sources/JSRunner/Core/`
  - `JavaScriptAdapter.swift` – protocol every adapter implements.
  - `JSRunner.swift` – thin wrapper around `JSContext`.
- `Sources/JSRunner/Adapters/`
  - `ConsoleAdapter.swift` – bridges to `ConsoleLogService`.
  - `CommandRunnerAdapter.swift` – bridges to `CommandRunnerService` and returns Promises.
  - `TemplateAdapter.swift` – synchronous starter that bridges to `TemplateService`.
  - `AsyncTemplateAdapter.swift` – Promise-based starter that bridges to `AsyncTemplateService`.
- `Sources/JSRunner/Services/`
  - `ConsoleLogService.swift` – converts `JSValue` messages into strings.
  - `CommandRunnerService.swift` – runs shell commands and returns their output.
  - `TemplateService.swift` – tiny synchronous demonstration service.
  - `AsyncTemplateService.swift` – coordinates parallel work and calls back once everything finishes.
- `Sources/RunJS/main.swift` – CLI entry point that registers adapters and runs a script file.
- `Tests/JSRunnerExamples.swift` – executable examples (double as documentation).
- `Examples/` – ready-to-run JavaScript snippets (`console.js`, `template.js`, `command_runner.js`, `async_template.js`).
- `Makefile` – helper commands for building, testing, and running.

## Quick start

```sh
# Build the CLI binary in ./build
make compile

# Run a JavaScript file from the repo's Examples folder (CLI waits for Promises)
make run ARGS=Examples/command_runner.js

# Execute the documented examples
make test
```

The CLI exposes, by default:

```js
// ConsoleAdapter → ConsoleLogService
console.log("JS says hi");

// TemplateAdapter → TemplateService
console.log(template.example());

// CommandRunnerAdapter → CommandRunnerService (Promise-based)
(async () => {
  const [first, second] = await Promise.all([
    commandRunner.run("echo hello"),
    commandRunner.run("echo world")
  ]);
  console.log(first.output + " & " + second.output);
})();

// AsyncTemplateAdapter → AsyncTemplateService (Promise helper template)
(async () => {
  const batch = await asyncTemplate.runAll(["a", "b"]);
  console.log(batch.join(","));
})();
```

## Create your own adapter

Adapters live in `Sources/JSRunner/Adapters/` and each file is self-contained. To add a new bridge:

1. Copy `TemplateAdapter.swift` (or `CommandRunnerAdapter.swift` if you prefer a production-focused example).
2. Create a service object that contains the actual Swift functionality.
3. Inject that service into the adapter initializer.
4. Return Promises from adapter methods if the work is asynchronous (see `CommandRunnerAdapter` / `AsyncTemplateAdapter`).
5. Register the adapter:
   ```swift
   let runner = try JSRunner()
   runner.register([
       ConsoleAdapter(service: ConsoleLogService()),
       CommandRunnerAdapter(service: CommandRunnerService()),
        TemplateAdapter(service: TemplateService()),
        AsyncTemplateAdapter(service: AsyncTemplateService()),
       MyNewAdapter()
   ])
   ```
6. Add a tiny example to `Tests/JSRunnerExamples.swift` so future readers understand how the adapter is meant to be used.

> **Tip:** Keep adapters focused—one Swift “service” per adapter. That way developers can glance at the folder and immediately see what JavaScript globals exist.

## Clean up

```sh
make clean
```

Removes the `build/` directory.
