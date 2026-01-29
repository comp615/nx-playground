import { greet } from '@playground/utils';
import { runApp } from '@playground/core';

const app = runApp('ViteApp');
const message = greet('World');

document.querySelector<HTMLDivElement>('#app')!.innerHTML = `
  <h1>${message}</h1>
  <p>App: ${app.name} v${app.version}</p>
`;
