window.handleOuterSpaceMessage = function handleOuterSpaceMessage(message) {
  const text = JSON.stringify(message);
  window.log.info(`Received: ${text}`);

  const box = document.getElementById('messages');
  if (box) {
    box.textContent = text;
  }
};

window.addEventListener('DOMContentLoaded', () => {
  window.log.info('HUD sample loaded');
});
