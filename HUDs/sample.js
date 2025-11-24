function handleOuterSpaceMessage(message) {
  try {
    const text = JSON.stringify(message);
    log.info(`Received: ${text}`);
    const box = document.getElementById('messages');
    log.info(b);
    if (box) box.textContent = text;
    hud.show();
  } catch (error) {
    log.error(error && error.stack ? error.stack : String(error));
  }
};

window.addEventListener('DOMContentLoaded', () => {
  log.info('HUD sample loaded');
});
