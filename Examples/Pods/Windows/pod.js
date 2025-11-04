// Windows Pod: gathers window data using aerospace CLI commands.
// Assumes the `aerospace` binary is available on the system; errors are reported in the payload.
async function handle(message) {
  log.info('windows pod collecting data');

  const windowsResult = await commandRunner
    .run('aerospace list-windows --workspace focused --json')
    .catch(error => ({ output: '[]', error: String(error) }));

  const focusedResult = await commandRunner
    .run('aerospace list-windows --focused --format "%{window-id}"')
    .catch(error => ({ output: '', error: String(error) }));

  let windows = [];
  let windowsError;
  try {
    windows = JSON.parse(windowsResult.output || '[]');
  } catch (error) {
    windowsError = String(error);
  }

  const focusedWindowId = parseInt(focusedResult.output || '', 10);

  const errors = [];
  if (windowsResult.error) errors.push(windowsResult.error);
  if (focusedResult.error) errors.push(focusedResult.error);
  if (windowsError) errors.push(windowsError);

  return {
    action: 'windows',
    windows,
    focusedWindowId: Number.isNaN(focusedWindowId) ? null : focusedWindowId,
    errors
  };
}
