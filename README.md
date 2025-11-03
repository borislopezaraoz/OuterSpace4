# RunJS

Minimal Swift + JavaScriptCore harness that evaluates JavaScript files, exposes Swift functions to JavaScript, and lets you extend the bridge through small adapters.

## Layout

- `Sources/JSRunner` — core library files you can reuse from other apps.
  - `JSRunner.swift` wraps `JSContext`, script loading, and error handling.
  - `ConsoleAdapter.swift` provides a `console.log` bridge (customisable writer).
  - `SwiftBindings.swift` defines the Swift functions that JavaScript can call.
  - `JavaScriptAdapter.swift` is the protocol for injecting adapters.
- `Sources/RunJS/main.swift` — command-line entry point.
- `Tests/JSRunnerExamples.swift` — executable examples serving as lightweight tests.
- `Makefile` — build helpers for common tasks.

## Usage

### Build the CLI

```sh
make compile
```

The compiled binary lives at `build/runjs`.

### Run a JavaScript file

```sh
make run ARGS=/path/to/script.js
```

Inside JavaScript you can call `console.log` and any Swift functions exposed via `SwiftBindings` (default namespace is `Swift`):

```js
console.log("JS says hi");
console.log(Swift.hello());
console.log(Swift.greet("Mars"));
```

### Extend Swift bindings

Add methods to `SwiftBindingsExports` and implement them in `SwiftBindings`. They become immediately available to JavaScript under the configured namespace. To expose additional Swift functionality, create another type that conforms to `JavaScriptAdapter` and register it when you instantiate `JSRunner`.

### Example-based tests

```sh
make test
```

This compiles and runs the examples in `Tests/JSRunnerExamples.swift`. Each example prints a `[PASS]` line when successful and a `[FAIL]` line otherwise.

### Clean build artefacts

```sh
make clean
```

Removes the `build/` directory.
