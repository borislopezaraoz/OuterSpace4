// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

const handler = window.webkit?.messageHandlers?.OuterSpace;
if (!handler) console.error('OuterSpace handler missing');

function send(service, method, args = {}) {
  handler?.postMessage({ service, method, args });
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
  runSafely(taskName, fn) {
    try {
      fn();
    } catch (error) {
      const messageText = error && error.message ? error.message : String(error);
      const stack = error && error.stack ? error.stack : '';
      this.log.error(`${taskName} failed\n${messageText}\n${stack}`);
    }
  }
};

const { hud, log } = window.outerSpace;
window.addEventListener('DOMContentLoaded', () => hud.ready());

function handleOuterSpaceMessage(message) {
  window.outerSpace.runSafely('handleMessage', () => {
    if (typeof window.outerSpace.onMessage !== 'function') {
      throw new Error('Define window.outerSpace.onMessage(message) in your HUD');
    }
    window.outerSpace.onMessage(message);
  });
}
