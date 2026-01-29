export function formatMessage(msg) {
    return `[Utils] ${msg}`;
}
export function greet(name) {
    return formatMessage(`Hello, ${name}!`);
}
