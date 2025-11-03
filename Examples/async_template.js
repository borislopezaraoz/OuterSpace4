// AsyncTemplateAdapter → AsyncTemplateService
(async function demo() {
  const result = await asyncTemplate.runAll(['one', 'two']);
  log.info(result.join(', '));
})();
