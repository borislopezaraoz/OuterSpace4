// Synchronous example demonstrating logging, template usage, and returning an object.
log.info('Sync example starting');
const greeting = template.example();
log.debug(`Template produced: ${greeting}`);

log.warn('Returning the final object');
({
  status: 'sync-complete',
  greeting,
  timestamp: Date.now()
});
