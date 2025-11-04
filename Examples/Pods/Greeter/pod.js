// Simple pod that echoes a greeting using TemplateAdapter functionality.
function handle(message) {
  log.info('Greeter pod received message');
  const name = message.name || 'world';
  return {
    greeting: `${template.example()} ${name}!`,
    receivedAt: Date.now()
  };
}
