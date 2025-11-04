// Windows Pod: gathers window data using aerospace CLI commands.
// Assumes the `aerospace` binary is available on the system.
async function handle(message) {
  log.info('windows pod collecting data');

  const [windowsResult, focusedResult] = await Promise.all([
    commandRunner.run('aerospace list-windows --workspace focused --json'),
    commandRunner.run('aerospace list-windows --focused --format "%{window-id}"')
  ]);

  let windows = [];
  try {
    windows = JSON.parse(windowsResult.output);
  } catch (error) {
    log.error(`Failed to parse windows JSON: ${error}`);
  }

  return {
    action: 'windows',
    windows,
    focusedWindowId: parseInt(focusedResult.output, 10)
  };
}
