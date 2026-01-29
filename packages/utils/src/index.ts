export function formatMessage(msg: string): string {
  return `[Utils] ${msg}`;
}

export function greet(name: string): string {
  return formatMessage(`Hello, ${name}!`);
}
