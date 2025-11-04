async function handle(message) {
  const result = await Promise.all([
    Promise.resolve(message.first),
    Promise.resolve(message.second)
  ]);
  return { combined: result.join('-') };
}
