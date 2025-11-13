codex resume 019a5921-2207-7af1-874e-cee98b301b54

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
- `Sources/Pod/` – pod runtime that keeps a JavaScript context alive and preloads HUDs.
- `Sources/HUD/` – reusable overlay window component plus a sample runner.
- `Sources/Services/` – shared Swift services used by adapters and pods.
- `Tests/main.swift` – lightweight harness that executes JSRunner and pod tests.
- `Tests/TestUtilities.swift` – helpers for the manual tests.
- `Examples/JSRunner` – ready-to-run JavaScript snippets (`sync_example.js`, `async_example.js`).
- `Examples/Pods` – sample pods (`Greeter`, `Windows`).
- `Makefile` – helper commands for building, testing, and running.

## Quick start

```sh
# Build binaries
make jsrunner
make pod
make hud

# Run bundled examples
make jsrunner-examples
make pods-examples
make hud-examples

# Execute the manual test harness
make test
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
    cmd.run('echo async-hello'),
    cmd.run('echo async-world')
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

## Pods and HUDs

Pods look for any `*.html` files in their home directory when they start. Each HTML file produces a hidden HUD window that can later be shown from the pod script. The `Examples/Pods/Windows` pod demonstrates this discovery behaviour.

Pod scripts can send fire-and-forget messages back to Swift using `pod.emit(payload)`:

```js
pod.emit({ event: 'pod-ready' });

async function handle(message) {
  pod.emit({ event: 'handle', incoming: message });
  // ...
}
```

The pod runtime logs these messages and can react to them internally (e.g. showing HUDs, printing metrics, forwarding to other services). No response is returned to JavaScript—`emit` is intentionally one-way.

Standalone HUDs (or the HUDs loaded by a pod) can now receive structured messages from Swift:

```swift
let hud = HUD(htmlURL: html)
hud.show()
hud.send(["title": "Message from Swift", "body": "Rendered by the webpage"])
```

The HTML stack is expected to expose `window.handleHUDMessage(message)`. If it is missing the message send fails and is logged from Swift. Messages arrive as JavaScript objects converted from the Swift dictionaries you send.

If you include the shared helper script (see `Examples/Pods/Windows/hud.js`), every HUD page gains a `window.log` helper (`info`, `warn`, `error`, `debug`) that routes messages back into the Swift logger:

```js
log.info('HUD JS is ready');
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
       LoggerAdapter(service: LoggerService(context: "CLI")),
       CommandRunnerAdapter(),
       TemplateAdapter(service: TemplateService()),
       AsyncTemplateAdapter(),
       MyNewAdapter()
   ])
   ```
6. Extend the manual test harness in `Tests/main.swift` so future readers understand how the adapter is meant to be used.

> **Tip:** Keep adapters focused—one Swift “service” per adapter. That way developers can glance at the folder and immediately see what JavaScript globals exist.

## Clean up

```sh
make clean
```

Removes the `build/` directory.
