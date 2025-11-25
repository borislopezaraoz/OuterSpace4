async function handleOuterSpaceMessage(message) {
  log.info('message received');
  document.getElementById('messages').textContent = JSON.stringify(message);
  hud.show();

  log.info('starting two sleep commands');
  const firstSleep = cmd.run('sleep 5');
  const secondSleep = cmd.run('sleep 5');
  log.info('waiting for both commands to finish');
  await Promise.all([firstSleep, secondSleep]);

  log.info('completed both commands, requesting exit');
  hud.exit();
}
