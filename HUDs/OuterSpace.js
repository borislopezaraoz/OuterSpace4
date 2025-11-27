// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

// Bridge helpers

const pendingRequests = new Map();
let nextRequestId = 1;

function send(service, method, args = {}) {
  window.webkit.messageHandlers.OuterSpace.postMessage({ service, method, args });
}

function requestResponse(service, method, args = {}) {
  return new Promise((resolve, reject) => {
    const requestId = nextRequestId++;
    pendingRequests.set(requestId, { resolve, reject });
    send(service, method, { ...args, requestId });
  });
}

function runSafely(fn) {
  try {
    fn();
  } catch (error) {
    const messageText = error?.message ?? String(error);
    const stack = error?.stack ?? '';
    log.error(`${messageText}\n${stack}`);
  }
}

// Public bridge APIs

window.hud = {
  ready: () => send('hud', 'ready'),
  show: () => send('hud', 'show'),
  hide: () => send('hud', 'hide'),
  exit: () => send('hud', 'exit'),
  respond: (requestId, payload) => send('hud', 'response', { requestId, payload }),
};

window.log = {
  debug: (message) => send('log', 'debug', { message }),
  info: (message) => send('log', 'info', { message }),
  warn: (message) => send('log', 'warn', { message }),
  error: (message) => send('log', 'error', { message }),
};

window.cmd = {
  run: (command) => requestResponse('cmd', 'run', { command }),
  json: (command) => requestResponse('cmd', 'json', { command }),
};

window.addEventListener('DOMContentLoaded', () => hud.ready());

// Message dispatch

function safelyHandleOuterSpaceMessage(message) {
  runSafely(() => {
    if (message.isResponse === true) return handleResponse(message);
    if (typeof window.handleOuterSpaceMessage !== 'function') {
      throw new Error('Define handleOuterSpaceMessage(message) in your HUD');
    }
    window.handleOuterSpaceMessage(message);
  });
}

function handleResponse(message) {
  const entry = pendingRequests.get(message.requestId);
  pendingRequests.delete(message.requestId);
  if (!entry) {
    log.warn(`Dropping response for unknown request ${message.requestId}`);
    return;
  }
  if (message.isError === true) {
    log.error(message.error);
    entry.reject(new Error(message.error ?? 'Request failed'));
  } else {
    entry.resolve(message.response);
  }
}
