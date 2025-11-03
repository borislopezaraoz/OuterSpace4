// AsyncTemplateAdapter → AsyncTemplateService
async function run() {
  const result = await asyncTemplate.runAll(['one', 'two']);
  log.info(result.join(', '));
}

run();
