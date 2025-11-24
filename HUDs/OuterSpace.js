// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

// MARK: Bridge primitives

const handler = window.webkit?.messageHandlers?.OuterSpace;

function send(service, method, args = {}) {
  handler?.postMessage({ service, method, args });
}

function runSafely(taskName, fn) {
  try {
    fn();
  } catch (error) {
    const messageText = error && error.message ? error.message : String(error);
    const stack = error && error.stack ? error.stack : '';
    outerSpace.log.error(`${taskName} failed\n${messageText}\n${stack}`);
    outerSpace.hud.show();
  }
}

function safeCallable(taskName, fn) {
  return (...args) => runSafely(taskName, () => fn(...args));
}

// MARK: Public outerSpace API

const outerSpace = {
  send,
  hud: {
    ready() { send('hud', 'ready'); },
    show() { send('hud', 'show'); },
    hide() { send('hud', 'hide'); }
  },
  log: {
    debug(message) { send('log', 'debug', { message }); },
    info(message) { send('log', 'info', { message }); },
    warn(message) { send('log', 'warn', { message }); },
    error(message) { send('log', 'error', { message }); }
  },
  runSafely,
  safeCallable
};

window.outerSpace = outerSpace;
window.log = outerSpace.log;
window.hud = outerSpace.hud;
window.addEventListener('DOMContentLoaded', () => outerSpace.hud.ready());

// MARK: Swift -> JS entry point

function handleOuterSpaceMessage(message) {
  runSafely('handleOuterSpaceMessage', () => {
    if (typeof window.handleOuterSpaceMessage !== 'function') {
      throw new Error('Define handleOuterSpaceMessage(message) in your HUD');
    }
    window.handleOuterSpaceMessage(message);
  });
}
