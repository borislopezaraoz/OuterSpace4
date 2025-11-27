# OuterSpace

OuterSpace is a Swift + WebKit framework for building HUDs with HTML/CSS/JS while keeping Swift services (logging, command execution, etc.) available through a bridge.

Each HUD is an `.html` file living under `OUTERSPACE_HOME`. When the app launches it loads every HTML file in that folder and exposes a simple message channel between Swift and the page.

## Layout

- `Sources/main.swift` - main program loads HUDs from `OUTERSPACE_HOME`
- `Sources/HUD.swift` – HUD window
- `Sources/Bridge.swift` - Swift <-> JS bridge
- `Sources/Services/` – shared Swift services (logger, command runner) that HUDs can invoke through adapters
- `HUDs/` – sample HUD home. Contains `OuterSpace.js` (the JS helper every HUD page must include) and `sample.html`
- `Tests/` – manual harness that currently exercises the command runner service
- `Makefile` – convenience targets for building, testing, and launching the helper

## Quick start

```sh
# Run OuterSpace
make run

# Run tests
make test
```

The targets rely on `OUTERSPACE_HOME`. The Makefile sets it to `$(PWD)/HUDs` for convenience; point it at your own directory when you create new HUDs.

## Creating a HUD

1. Create an HTML file under your HUD home (the folder pointed at by `OUTERSPACE_HOME`).
2. Include `OuterSpace.js` (the shared helper) with a relative path:
   ```html
   <script src="OuterSpace.js"></script>
   ```
3. Define `window.handleOuterSpaceMessage = async function (message) { ... }` so Swift can send payloads into your page.
4. Use `window.log.debug/info/warn/error` (provided by `OuterSpace.js`) to log back to Swift:
   ```js
   window.log.info('HUD is alive');
   ```
5. Start the helper (`make run` or `OUTERSPACE_HOME=/path/to/huds build/hud`). Use the bridge to request showing/hiding when your HUD is ready.

Every page is loaded via `WKWebView.loadFileURL`, so standard relative paths work for scripts and assets living next to the HTML file. HUD windows float above other apps and can be styled freely with CSS.

## Messaging from Swift

Swift can send any JSON-serializable dictionary to a HUD:

```swift
hud.send(["event": "tick", "payload": 42])
```

The page receives the payload through your `handleOuterSpaceMessage` implementation. Errors are logged if the handler is missing or raises an exception.

## Messaging from JavaScript

`OuterSpace.js` exposes helper APIs so your JS can invoke Swift functionality:

- `hud.ready()`, `hud.show()`, `hud.hide()` – control window visibility
- `hud.respond(requestId, payload)` – reply to a Swift request (e.g., after user input)
- `log.debug/info/warn/error(message)` – routes logs back to Swift
- `cmd.run(command)` – runs a shell command and returns a Promise that resolves to whatever the command printed
- `cmd.json(command)` – runs a command expected to produce JSON; the Promise resolves to the parsed object

Errors are logged automatically and reject the Promise. You can inspect `HUDs/OuterSpace.js` to see the exact message format (`{ service, method, args }`).

## Activating HUDs from other processes

The app exposes a UNIX domain socket named `OuterSpace.socket` under `OUTERSPACE_HOME`. Send the name of the HUD (typically the HTML filename) to activate it:

```sh
printf 'sample\n' | socat - UNIX-CONNECT:$OUTERSPACE_HOME/OuterSpace.socket
# -> OK Activated HUD(sample)
```

Behind the scenes the helper forwards a simple `{"event":"socket-activate"}` message to the HUD, which you can use as a signal to update your UI. Any tool capable of writing to a UNIX socket (`socat`, Python, etc.) can trigger HUDs this way.

You can also send JSON payloads and await responses. For example, the `Selector` HUD ships with the repo and can display a list of choices:

```sh
printf 'Selector {"items":["One","Two","Three"]}\n' | tools/outerspace-cli.py
# <- {"selection":"Two"}
```

The CLI call blocks until the HUD responds via `hud.respond(requestId, payload)`, so you can build pipelines where Swift/JS sits between two terminal commands.

## Tests

`make test` builds a tiny harness that currently exercises `CommandRunner`. As more services are bridged into HUDs, add matching tests under `Tests/Services/` so behaviour stays well documented.

## Clean up

```sh
make clean
```

Removes the `build/` products.
