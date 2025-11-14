log.info("Windows HUD page loaded");

log.info({ foo: 1, bar: { nested: true } });

log.warn(null);

try {
  throw new Error('HUD JS sample error');
} catch (error) {
  log.error(error);
}
