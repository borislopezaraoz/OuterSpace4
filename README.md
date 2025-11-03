# RunJS

Minimal Swift + JavaScriptCore harness that evaluates JavaScript files, exposes Swift functions to JavaScript, and keeps the Swift ⇄ JS boundary explicit via tiny “adapter” types.

## Layout

- `Sources/JSRunner/Core/`
  - `JavaScriptAdapter.swift` – protocol every adapter implements.
  - `JSRunner.swift` – thin wrapper around `JSContext`.
- `Sources/JSRunner/Adapters/`
  - `ConsoleAdapter.swift` – bridges to `ConsoleLogService`.
  - `CommandRunnerAdapter.swift` – bridges to `CommandRunnerService`.
  - `TemplateAdapter.swift` – heavily commented copy/paste starter (bridges to `TemplateService`).
- `Sources/JSRunner/Services/`
  - `ConsoleLogService.swift` – converts `JSValue` messages into strings.
  - `CommandRunnerService.swift` – runs shell commands and returns their output.
  - `TemplateService.swift` – tiny demonstration service used by the template adapter.
- `Sources/RunJS/main.swift` – CLI entry point that registers adapters and runs a script file.
- `Tests/JSRunnerExamples.swift` – executable examples (double as documentation).
- `Examples/` – ready-to-run JavaScript snippets (see `Examples/basic.js`).
- `Makefile` – helper commands for building, testing, and running.

## Quick start

```sh
# Build the CLI binary in ./build
make compile

# Run a JavaScript file from the repo's Examples folder
make run ARGS=Examples/basic.js

# Execute the documented examples
make test
```

The CLI exposes, by default:

```js
console.log("JS says hi");                     // ConsoleAdapter → ConsoleLogService
console.log(template.example());               // TemplateAdapter → TemplateService
console.log(commandRunner.run("echo hello"));  // CommandRunnerAdapter → CommandRunnerService
```

## Create your own adapter

Adapters live in `Sources/JSRunner/Adapters/` and each file is self-contained. To add a new bridge:

1. Copy `TemplateAdapter.swift` (or `CommandRunnerAdapter.swift` if you prefer a production-focused example).
2. Create a service object that contains the actual Swift functionality.
3. Inject that service into the adapter initializer.
4. Register the adapter:
   ```swift
   let runner = try JSRunner()
   runner.register([
       ConsoleAdapter(service: ConsoleLogService()),
       CommandRunnerAdapter(service: CommandRunnerService()),
       TemplateAdapter(service: TemplateService()),
       MyNewAdapter()
   ])
   ```
5. Add a tiny example to `Tests/JSRunnerExamples.swift` so future readers understand how the adapter is meant to be used.

> **Tip:** Keep adapters focused—one Swift “service” per adapter. That way developers can glance at the folder and immediately see what JavaScript globals exist.

## Clean up

```sh
make clean
```

Removes the `build/` directory.
