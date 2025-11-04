// Async example showing logging, parallel command execution, and returning a result.
log.info('Async example starting');

async function run() {
  const [hello, world] = await Promise.all([
    cmd.run('echo async-hello'),
    cmd.run('echo async-world')
  ]);

  log.debug(`First command: ${hello.output}`);
  log.debug(`Second command: ${world.output}`);

  const processed = await Promise.all([
    asyncTemplate.process('one'),
    asyncTemplate.process('two')
  ]);

  log.warn('Returning async result');
  return {
    status: 'async-complete',
    commands: [hello.output, world.output],
    processed
  };
}

run();
