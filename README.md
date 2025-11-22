# OuterSpace HUDs

OuterSpace is a minimal Swift + WebKit playground for building tiny on-screen HUDs with HTML/CSS/JS while keeping Swift services (logging, command execution, etc.) available through a thin bridge.

Each HUD is just an `.html` file living under `OUTERSPACE_HOME`. When the helper app launches it loads every HTML file in that folder, shows one floating window per file, and exposes a simple message channel between Swift and the page.

## Layout

- `Sources/HUD.swift`, `Sources/JSBridge.swift`, `Sources/main.swift` – HUD window, JS bridge, and the helper entry point that enumerates HUDs from `OUTERSPACE_HOME`.
- `Sources/Services/` – shared Swift services (logger, command runner) that HUDs can invoke through adapters.
- `HUDs/` – sample HUD home. Contains `OuterSpace.js` (the JS helper every HUD page must include) and `sample.html`.
- `Tests/` – tiny manual harness that currently exercises the command runner service.
- `Makefile` – convenience targets for building, testing, and launching the helper.

## Quick start

```sh
# Build the helper app
make hud

# Run the sample HUDs (uses HUDs/ as OUTERSPACE_HOME)
make hud-examples

# Execute the tiny service test suite
make test
```

The targets rely on `OUTERSPACE_HOME`. The Makefile sets it to `$(PWD)/HUDs` for convenience; point it at your own directory when you create new HUDs.

## Creating a HUD

1. Create an HTML file under your HUD home (the folder pointed at by `OUTERSPACE_HOME`).
2. Include `OuterSpace.js` (the shared helper) with a relative path:
   ```html
   <script src="OuterSpace.js"></script>
   ```
3. Define `window.handleOuterSpaceMessage = function (message) { ... }` so Swift can send payloads into your page.
4. Use `window.log.debug/info/warn/error` (provided by `OuterSpace.js`) to log back to Swift:
   ```js
   window.log.info('HUD is alive');
   ```
5. Start the helper (`make hud-examples` or `OUTERSPACE_HOME=/path/to/huds build/hud`). One HUD window appears per HTML file.

Every page is loaded via `WKWebView.loadFileURL`, so standard relative paths work for scripts and assets living next to the HTML file. HUD windows float above other apps and can be styled freely with CSS.

## Messaging from Swift

Swift can send any JSON-serializable dictionary to a HUD:

```swift
hud.send(["event": "tick", "payload": 42])
```

The page receives the payload through your `handleOuterSpaceMessage` implementation. Errors are logged if the handler is missing or raises an exception.

## Messaging from JavaScript

`OuterSpace.js` exposes a single `send(service, method, args)` helper rooted in `window.log.*`. Today only log forwarding is wired up, but the same pattern will be used for other services (command runner, HUD-to-HUD messaging, etc.). You can inspect `HUDs/OuterSpace.js` to see exactly what gets posted to Swift (`{ service, method, args }`).

## Tests

`make test` builds a tiny harness that currently exercises `CommandRunnerService`. As more services are bridged into HUDs, add matching tests under `Tests/Services/` so behaviour stays well documented.

## Clean up

```sh
make clean
```

Removes the `build/` products.
