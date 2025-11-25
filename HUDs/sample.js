async function handleOuterSpaceMessage(message) {
  log.info('message received');
  const text = JSON.stringify(message);
  const box = document.getElementById('messages');
  box.textContent = text;
  hud.show();

  const output = await cmd.run('echo sample-run');
  log.info(`[cmd.run] -> ${output}`);

  const json = await cmd.json("echo '{\"status\":\"ok\"}'");
  log.info(`[cmd.json] -> ${JSON.stringify(json)}`);
}
