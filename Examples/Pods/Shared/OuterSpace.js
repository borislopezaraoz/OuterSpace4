const handlers = window.webkit && window.webkit.messageHandlers;
if (!handlers || !handlers.OuterSpace) {
  throw new Error("OuterSpace bridge missing");
}
const send = (service, method, args = {}) => {
  handlers.OuterSpace.postMessage({ service, method, args });
};
window.log = window.log || {};
window.log.info = (message) => send("log", "info", { message: message ?? "" });
window.log.warn = (message) => send("log", "warn", { message: message ?? "" });
window.log.error = (message) => send("log", "error", { message: message ?? "" });
window.log.debug = (message) => send("log", "debug", { message: message ?? "" });
