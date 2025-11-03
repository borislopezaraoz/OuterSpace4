(async function main() {
  const [first, second] = await Promise.all([
    commandRunner.run('echo hello'),
    commandRunner.run('echo world')
  ]);
  console.log(first.output + ' & ' + second.output);
})();
