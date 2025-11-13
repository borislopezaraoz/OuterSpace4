const handlers = window.webkit.messageHandlers;
const send = (level) => (...args) => handlers.log.postMessage({
    level,
    message: args[0] ?? ''
});
window.log = window.log || {};
window.log.info = send('info');
window.log.warn = send('warn');
window.log.error = send('error');
window.log.debug = send('debug');

log.info("Windows HUD page loaded");
