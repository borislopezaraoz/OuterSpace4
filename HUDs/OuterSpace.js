// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

function send(service, method, args = {}) {
  window.webkit?.messageHandlers?.OuterSpace.postMessage({ service, method, args });
}

const bridge = {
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
  }
};

bridge.runSafely = function runSafely(taskName, fn) {
  try {
    fn();
  } catch (error) {
    const messageText = error && error.message ? error.message : String(error);
    const stack = error && error.stack ? error.stack : '';
    bridge.log.error(`${taskName} failed\n${messageText}\n${stack}`);
    bridge.hud.show();
  }
};

bridge.safeCallable = function safeCallable(taskName, fn) {
  return (...args) => bridge.runSafely(taskName, () => fn(...args));
};

window.outerSpace = bridge;

const { hud, log } = bridge;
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
