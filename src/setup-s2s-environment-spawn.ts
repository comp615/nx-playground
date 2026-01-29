#!/usr/bin/env tsx
import { spawn } from 'child_process';

if (process.env.CI === 'true') {
  console.log('Running in CI environment, skipping S2S setup');
  process.exit(0);
}

console.log('Starting S2S environment setup...');

// Simulate sq local-to-staging - a long-running process
const child = spawn('node', ['-e', "setInterval(() => console.log('s2s: running'), 500)"], {
  stdio: 'inherit',
});

// Forward signals to child process
process.on('SIGTERM', () => {
  console.log('setup-s2s: received SIGTERM, killing child...');
  child.kill('SIGTERM');
});

process.on('SIGINT', () => {
  console.log('setup-s2s: received SIGINT, killing child...');
  child.kill('SIGINT');
});

// Exit when child exits
child.on('exit', (code) => {
  console.log(`setup-s2s: child exited with code ${code}`);
  process.exit(code ?? 0);
});
