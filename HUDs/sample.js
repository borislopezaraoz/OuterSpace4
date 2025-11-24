window.outerSpace.onMessage = function onOuterSpaceMessage(message) {
  const text = JSON.stringify(message);
  const box = document.getElementById('messages');
  box.textContent = text;
  window.outerSpace.hud.show();
};
