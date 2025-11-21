// OuterSpace.js
// Minimal bridge helper expected to be included by every HUD HTML.

(function () {
  const handler = window.webkit?.messageHandlers?.OuterSpace;
  if (!handler) {
    console.error('OuterSpace handler missing');
    return;
  }

  function send(service, method, args = {}) {
    handler.postMessage({ service, method, args });
  }

  window.log = {
    debug(message) { send('log', 'debug', { message }); },
    info(message)  { send('log', 'info', { message }); },
    warn(message)  { send('log', 'warn', { message }); },
    error(message) { send('log', 'error', { message }); }
  };

  // Placeholder for future services (e.g., command runner, HUD-to-HUD messaging).
})();
