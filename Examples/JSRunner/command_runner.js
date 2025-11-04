// Demonstrates running shell commands via CommandRunnerAdapter.
async function run() {
  const [first, second] = await Promise.all([
    commandRunner.run('echo hello'),
    commandRunner.run('echo world')
  ]);
  log.info(`${first.output} & ${second.output}`);
}

run();
