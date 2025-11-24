function handleOuterSpaceMessage(message) {
  log.info('message received');
  const text = JSON.stringify(message);
  const box = document.getElementById('messages');
  box.textContent = text;
  hud.show();
}
