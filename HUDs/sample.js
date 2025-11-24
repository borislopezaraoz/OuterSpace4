async function handleOuterSpaceMessage(message) {
  if (message.service === 'cmd') {
    const status = `[cmd] ${message.method}: ${message.command}`;
    const details = message.output ?? JSON.stringify(message.value ?? message.error);
    log.info(`${status} -> ${details}`);
    return;
  }

  log.info('message received');
  const text = JSON.stringify(message);
  const box = document.getElementById('messages');
  box.textContent = text;
  hud.show();

  try {
    const output = await cmd.run('echo sample-run');
    log.info(`[cmd.run] -> ${output}`);

    const json = await cmd.json("echo '{\"status\":\"ok\"}'");
    log.info(`[cmd.json] -> ${JSON.stringify(json)}`);
  } catch (error) {
    log.error(`[cmd] ${error.message}`);
  }
}
