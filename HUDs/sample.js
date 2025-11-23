function handleOuterSpaceMessage(message) {
  const text = JSON.stringify(message);
  log.info(`Received: ${text}`);
  const box = document.getElementById('messages');
  if (box) box.textContent = text;
  hud.show();
};
