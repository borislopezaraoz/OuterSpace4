// AsyncTemplateAdapter → custom async Swift work
async function run() {
  const results = await Promise.all([
    asyncTemplate.process('one'),
    asyncTemplate.process('two')
  ]);
  log.info(results.join(', '));
}

run();
