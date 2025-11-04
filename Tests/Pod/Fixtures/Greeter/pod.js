function handle(message) {
  return {
    reply: `hi ${message.name}`,
    length: message.name.length
  };
}
