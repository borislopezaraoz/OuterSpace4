// Demonstrates default adapters: console logging, synchronous template, async patterns.
(async function main() {
  console.log("JS says hi");
  console.log(template.example());

  const commands = [
    commandRunner.run('echo hello'),
    commandRunner.run('echo world')
  ];
  const [first, second] = await Promise.all(commands);
  console.log(first.output + ' & ' + second.output);

  const batch = await asyncTemplate.runAll(['one', 'two']);
  console.log(batch.join(', '));
})();
