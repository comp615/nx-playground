# nx-playground

An Nx monorepo with Vite packages for testing and experimentation.

## Packages

- **packages/utils** - Utility library
- **packages/core** - Core library (depends on utils)
- **packages/vite-app** - Vite application (depends on core)

## Usage

```bash
pnpm install

# Build all packages
pnpm nx run-many -t build

# Run the Vite app dev server
pnpm nx dev vite-app
```

## Plugins

- `plugins/stats-plugin.js` - Custom Nx plugin for task stats testing
