// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

const handler = window.webkit?.messageHandlers?.OuterSpace;
if (!handler) console.error('OuterSpace handler missing');

function send(service, method, args = {}) {
  handler?.postMessage({ service, method, args });
}

window.hud = {
  ready() { send("hud", "ready"); },
  show() { send("hud", "show"); },
  hide() { send("hud", "hide"); }
};

window.log = {
  debug(message) { send('log', 'debug', { message }); },
  info(message) { send('log', 'info', { message }); },
  warn(message) { send('log', 'warn', { message }); },
  error(message) { send('log', 'error', { message }); }
};

window.addEventListener('DOMContentLoaded', () => {
  window.hud.ready();
});
