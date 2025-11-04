# RunJS

Minimal Swift + JavaScriptCore harness that evaluates JavaScript files, exposes Swift functions to JavaScript, and keeps the Swift ⇄ JS boundary explicit via tiny “adapter” types.

## Layout

- `Sources/JSRunner/Core/`
  - `JavaScriptAdapter.swift` – protocol every adapter implements.
  - `JSRunner.swift` – thin wrapper around `JSContext`.
- `Sources/JSRunner/Adapters/`
  - `LoggerAdapter.swift` – bridges to `LoggerService`.
  - `CommandRunnerAdapter.swift` – bridges to `CommandRunnerService` and returns Promises.
  - `TemplateAdapter.swift` – synchronous starter that bridges to `TemplateService`.
  - `AsyncTemplateAdapter.swift` – Promise-based starter that bridges to `AsyncProcessorService` (replace with your own async service).
- `Sources/Services/`
  - `LoggerService.swift` – formats timestamped log lines.
  - `CommandRunnerService.swift` – runs shell commands and returns their output.
  - `TemplateService.swift` – tiny synchronous demonstration service.
  - `AsyncProcessorService.swift` – simple async example used by `AsyncTemplateAdapter`.
- `Sources/JSRunner/main.swift` – CLI entry point that registers adapters and runs a script file.
- `Tests/JSRunner` – executable examples (double as documentation) split per adapter.
- `Tests/Pod` – pod-specific tests.
- `Examples/JSRunner` – ready-to-run JavaScript snippets (`sync_example.js`, `async_example.js`).
- `Examples/Pods` – sample pods (`Greeter`, `Windows`).
- `Makefile` – helper commands for building, testing, and running.

## Quick start

```sh
# Build the CLI binary in ./build
make jsrunner

# Run the bundled examples
make jsrunner-examples

# Execute the documented examples
make test

# Run pod examples
make pods-examples
```

The CLI exposes, by default:

```js
// Synchronous example
log.info('Sync example starting');
const greeting = template.example();
log.debug(`Template produced: ${greeting}`);
({ status: 'sync-complete', greeting, timestamp: Date.now() });

// Async example
async function run() {
  const [first, second] = await Promise.all([
    commandRunner.run('echo async-hello'),
    commandRunner.run('echo async-world')
  ]);
  log.debug(`First command: ${first.output}`);
  log.debug(`Second command: ${second.output}`);
  const processed = await Promise.all([
    asyncTemplate.process('one'),
    asyncTemplate.process('two')
  ]);
  return { status: 'async-complete', commands: [first.output, second.output], processed };
}
run();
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
       LoggerAdapter(service: LoggerService()),
       CommandRunnerAdapter(service: CommandRunnerService()),
       TemplateAdapter(service: TemplateService()),
       AsyncTemplateAdapter(),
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
