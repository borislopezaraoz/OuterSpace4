async function handle(message) {
  const [windowsCmd, focusedCmd] = await Promise.all([
    commandRunner.run('aerospace list-windows --workspace focused --json'),
    commandRunner.run('aerospace list-windows --focused --format "%{window-id}"')
  ]);

  let windows = [];
  try {
    windows = JSON.parse(windowsCmd.output || '[]');
  } catch (error) {
    log.error(`Failed to parse windows JSON: ${error}`);
  }

  const focusedWindowId = parseInt(focusedCmd.output || '', 10);
  return {
    action: 'windows',
    windows,
    focusedWindowId: Number.isNaN(focusedWindowId) ? null : focusedWindowId
  };
}
