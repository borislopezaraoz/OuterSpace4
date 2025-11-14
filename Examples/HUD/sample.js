// Basic renderer that displays the latest message inside the HUD body.
function handleHUDMessage(message) {
  log.info("message received");
  const target = document.getElementById("message");
  if (!target) {
    return;
  }
  const { title, body, ...rest } = message || {};
  const lines = [];
  if (title) {
    lines.push(title);
  }
  if (body) {
    lines.push(body);
  }
  if (Object.keys(rest).length > 0) {
    lines.push(JSON.stringify(rest, null, 2));
  }
  target.textContent = lines.join("\n") || JSON.stringify(message);
};

log.info("HUD sample page loaded");
