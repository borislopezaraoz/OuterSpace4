// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

const bridgeHandler = window.webkit?.messageHandlers?.OuterSpace;

function send(service, method, args = {}) {
  bridgeHandler?.postMessage({ service, method, args });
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

window.outerSpace = {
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

const { hud, log } = window.outerSpace;
window.log = log;
window.hud = hud;
window.addEventListener('DOMContentLoaded', () => hud.ready());

function handleOuterSpaceMessage(message) {
  runSafely('handleOuterSpaceMessage', () => {
    if (typeof window.handleOuterSpaceMessage !== 'function') {
      throw new Error('Define handleOuterSpaceMessage(message) in your HUD');
    }
    window.handleOuterSpaceMessage(message);
  });
}
