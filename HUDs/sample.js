function handleOuterSpaceMessage(message) {
  try {
    const text = JSON.stringify(message);
    log.info(`Received: ${text}`);
    const box = document.getElementById('messages');
    log.info(b);
    if (box) box.textContent = text;
    hud.show();
  } catch (error) {
    const message = error && error.message ? error.message : String(error);
    const stack = error && error.stack ? error.stack : '';
    log.error(`${message}\n${stack}`);
  }
};

window.addEventListener('DOMContentLoaded', () => {
  log.info('HUD sample loaded');
});
