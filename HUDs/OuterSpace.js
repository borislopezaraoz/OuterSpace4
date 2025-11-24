// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

// handles incoming message & logs any errors
function safelyHandleOuterSpaceMessage(message) {
  runSafely('handleOuterSpaceMessage', () => {
    if (typeof window.handleOuterSpaceMessage !== 'function') {
      throw new Error('Define handleOuterSpaceMessage(message) in your HUD');
    }
    // user must define this function:
    window.handleOuterSpaceMessage(message);
  });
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

function safeCallable(taskName, fn) {
  return (...args) => runSafely(taskName, () => fn(...args));
}
