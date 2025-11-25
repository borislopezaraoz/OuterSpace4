async function handleOuterSpaceMessage(message) {
  log.info('message received');
  document.getElementById('messages').textContent = JSON.stringify(message);
  // hud.show();

  log.info("running commands in parallel...");
  const [result1, result2] = await Promise.all(
    ['sleep 3 && echo A', 'sleep 3 && echo B'].map(cmd.run)
  );

  log.info(result1);
  log.info(result2);

  // log.info("exiting...");
  // hud.exit();
}
