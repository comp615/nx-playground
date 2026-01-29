import { formatMessage } from '@playground/utils';

export function createApp(name: string) {
  console.log(formatMessage(`Creating app: ${name}`));
  return { name, version: '1.0.0' };
}

export function runApp(name: string) {
  const app = createApp(name);
  console.log(formatMessage(`Running ${app.name} v${app.version}`));
  return app;
}
