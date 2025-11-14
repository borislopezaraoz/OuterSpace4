const send = (service, method, args = {}) => {
  const outerSpace = window.webkit?.messageHandlers?.OuterSpace;
  if (!outerSpace) throw new Error('OuterSpace bridge missing');
  outerSpace.postMessage({ service, method, args });
};

window.log = {};
['debug', 'info', 'warn', 'error'].forEach((level) => {
  window.log[level] = (message) => {
    send('log', level, { message });
  };
});
