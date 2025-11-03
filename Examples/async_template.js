(async function demo() {
  const result = await asyncTemplate.runAll(['one', 'two']);
  console.log(result.join(', '));
})();
