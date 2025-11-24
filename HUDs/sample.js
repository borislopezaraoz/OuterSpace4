window.outerSpaceHandleMessage = function outerSpaceHandleMessage(message) {
  const text = JSON.stringify(message);
  log.info(`Received: ${text}`);
  const box = document.getElementById('messages');
  log.info(b);
  if (box) box.textContent = text;
  hud.show();
};
