let currentRequestId = null;

function handleOuterSpaceMessage(message) {
  const items = message.items || message.payload?.items;
  if (!Array.isArray(items)) {
    log.warn('Selector HUD received invalid items payload');
    return;
  }
  currentRequestId = message.requestId ?? message.payload?.requestId ?? null;
  renderItems(items);
  document.getElementById('status').textContent = `Showing ${items.length} options`;
  hud.show();
}

function renderItems(items) {
  const list = document.getElementById('items');
  list.innerHTML = '';
  items.forEach((item) => {
    const li = document.createElement('li');
    li.textContent = item;
    li.addEventListener('click', () => choose(item));
    list.appendChild(li);
  });
}

function choose(value) {
  if (currentRequestId == null) {
    log.warn('No pending request to respond to');
    return;
  }
  hud.respond(currentRequestId, { selection: value });
  currentRequestId = null;
  hud.hide();
  document.getElementById('status').textContent = `Selected ${value}`;
}

window.addEventListener('keyup', (event) => {
  if (event.key === 'Escape' && currentRequestId != null) {
    hud.respond(currentRequestId, { cancelled: true });
    currentRequestId = null;
    hud.hide();
    document.getElementById('status').textContent = 'Selection cancelled';
  }
});
