// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

// handles incoming message & logs any errors
function safelyHandleOuterSpaceMessage(message) {
  runSafely('handleOuterSpaceMessage', () => {
    if (message.service === 'cmd') {
      handleCommandResponse(message);
      return;
    }

    if (typeof window.handleOuterSpaceMessage !== 'function') {
      throw new Error('Define handleOuterSpaceMessage(message) in your HUD');
    }
    window.handleOuterSpaceMessage(message);
  });
}

function handleCommandResponse(message) {
  const { requestId } = message;
  if (!pendingCommands.has(requestId)) {
    log.warn(`Dropping cmd response for unknown request ${requestId}`);
    return;
  }

  const { resolve, reject } = pendingCommands.get(requestId);
  pendingCommands.delete(requestId);

  switch (message.method) {
  case 'runResult':
    resolve(message.output);
    break;
  case 'jsonResult':
    resolve(message.value);
    break;
  case 'error':
    reject(new Error(message.error ?? 'Unknown command error'));
    break;
  default:
    reject(new Error(`Unknown cmd method ${message.method}`));
  }
}

// User can use this API to talk with Swift bridge:

window.hud = {
  ready: () => send('hud', 'ready'),
  show: () => send('hud', 'show'),
  hide: () => send('hud', 'hide')
};

window.log = {
  debug: (message) => send('log', 'debug', { message }),
  info: (message) => send('log', 'info', { message }),
  warn: (message) => send('log', 'warn', { message }),
  error: (message) => send('log', 'error', { message })
};

let nextCommandId = 1;
const pendingCommands = new Map();

function callCommand(method, command) {
  return new Promise((resolve, reject) => {
    const requestId = nextCommandId++;
    pendingCommands.set(requestId, { resolve, reject });
    send('cmd', method, { command, requestId });
  });
}

window.cmd = {
  run: (command) => callCommand('run', command),
  json: (command) => callCommand('json', command)
};

// tells Swift bridge that the page is ready to handle messages
window.addEventListener('DOMContentLoaded', () => hud.ready());

// send a message to Swift bridge
function send(service, method, args = {}) {
  // if the bridge is not installed this will fail silently
  // we can't talk with Swift side, no logs, nothing
  window.webkit.messageHandlers.OuterSpace.postMessage({ service, method, args });
}

// runs a task making sure any errors are logged
function runSafely(taskName, fn) {
  try {
    fn();
  } catch (error) {
    const messageText = error && error.message ? error.message : String(error);
    const stack = error && error.stack ? error.stack : '';
    log.error(`${taskName} failed\n${messageText}\n${stack}`);
  }
}
