async function handle(message) {
  const [windows, focusedWindowId] = await Promise.all([
    cmd.json('aerospace list-windows --workspace focused --json'),
    cmd.int('aerospace list-windows --focused --format "%{window-id}"')
  ]);

  return {
    action: 'windows',
    windows,
    focusedWindowId
  };
}
