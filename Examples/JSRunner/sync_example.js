// Synchronous example demonstrating logging, command execution, and returning an object.
log.info('Sync example starting');
const hello = commandRunner.runSync('echo sync-hello');
log.debug(`Command output: ${hello.output}`);

log.warn('Returning the final object');
({
  status: 'sync-complete',
  commandOutput: hello.output,
  timestamp: Date.now()
});
