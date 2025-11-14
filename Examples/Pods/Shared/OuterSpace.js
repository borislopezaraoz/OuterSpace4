const send = (service, method, args = {}) => {
  const handlers = window.webkit && window.webkit.messageHandlers;
  if (!handlers || !handlers.OuterSpace) {
    throw new Error('OuterSpace bridge missing');
  }
  handlers.OuterSpace.postMessage({ service, method, args });
};

const log = (level) => (message) => send('log', level, { message: message ?? '' });
window.log = {
  info: log('info'),
  warn: log('warn'),
  error: log('error'),
  debug: log('debug')
};
