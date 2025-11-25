async function handleOuterSpaceMessage(message) {
  log.info('message received');
  document.getElementById('messages').textContent = JSON.stringify(message);
  hud.show();

  const output = await cmd.run('echo sample-run');
  log.info(`[cmd.run] -> ${output}`);

  const json = await cmd.json("echo '{\"status\":\"ok\"}'");
  log.info(`[cmd.json] -> ${JSON.stringify(json)}`);
}
