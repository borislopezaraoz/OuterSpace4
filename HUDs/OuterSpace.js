// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

const pendingRequests = new Map();
let nextRequestId = 1;

function send(service, method, args = {}) {
  window.webkit.messageHandlers.OuterSpace.postMessage({ service, method, args });
}

function sendAsync(service, method, args = {}) {
  return new Promise((resolve, reject) => {
    const requestId = nextRequestId++;
    pendingRequests.set(requestId, { service, method, resolve, reject });
    send(service, method, { ...args, requestId });
  });
}

function runSafely(taskName, fn) {
  try {
    fn();
  } catch (error) {
    const messageText = error && error.message ? error.message : String(error);
    const stack = error && error.stack ? error.stack : '';
    log.error(`${taskName} failed\n${messageText}\n${stack}`);
  }
}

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

window.cmd = {
  run: (command) => sendAsync('cmd', 'run', { command }),
  json: (command) => sendAsync('cmd', 'json', { command })
};

window.addEventListener('DOMContentLoaded', () => hud.ready());

function safelyHandleOuterSpaceMessage(message) {
  runSafely('handleOuterSpaceMessage', () => {
    if (typeof message.requestId === 'number' && pendingRequests.has(message.requestId)) {
      handleAsyncResponse(message);
      return;
    }

    if (typeof window.handleOuterSpaceMessage !== 'function') {
      throw new Error('Define handleOuterSpaceMessage(message) in your HUD');
    }
    window.handleOuterSpaceMessage(message);
  });
}

function handleAsyncResponse(message) {
  const entry = pendingRequests.get(message.requestId);
  pendingRequests.delete(message.requestId);

  if (!entry) {
    log.warn(`Dropping async response for unknown request ${message.requestId}`);
    return;
  }

  if (message.method === 'error') {
    entry.reject(new Error(message.error ?? 'Request failed'));
    return;
  }

  entry.resolve(message.value);
}
