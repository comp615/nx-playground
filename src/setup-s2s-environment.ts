#!/usr/bin/env tsx
import { execSync } from 'child_process';

// Normal behavior - long running process
execSync('sq local-to-staging', { stdio: 'inherit' });
