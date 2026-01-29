# Handoff: Apply Continuous Tasks Stats Fix to Nx Repository

## Overview

This document provides instructions for applying a fix to the Nx repository that ensures continuous tasks are properly recorded in `postTasksExecution` lifecycle hook when the user sends Ctrl-C (SIGINT/SIGTERM).

## Related Issues and PRs

- Issue: [#33561 - postTasksExecution hook does not consistently include continuous tasks](https://github.com/nrwl/nx/issues/33561)
- Issue: [#33586 - Differing behavior for continuous tasks with and without nx daemon](https://github.com/nrwl/nx/issues/33586)
- Previous PR attempt: [#33562 - fix(core): include continuous tasks in taskResults](https://github.com/nrwl/nx/pull/33562)
- Related PR: [#33572 - fix(core): run post-task lifecycle for run-command parallel executions](https://github.com/nrwl/nx/pull/33572)

## The Fix

The fix requires changes to two files in `packages/nx/src/tasks-runner/`:

### 1. `forked-process-task-runner.ts`

Add an `onBeforeCleanup` callback mechanism:

```typescript
// Add property to class
private onBeforeCleanupCallback?: () => void;

// Modify cleanup() method - call callback before killing processes
cleanup(signal?: NodeJS.Signals) {
  if (this.onBeforeCleanupCallback) {
    this.onBeforeCleanupCallback();
  }
  // ... existing cleanup code
}

// Add new method
onBeforeCleanup(callback: () => void) {
  this.onBeforeCleanupCallback = callback;
}
```

### 2. `task-orchestrator.ts`

Register the callback and add stats recording method:

```typescript
// In init() method, after ForkedProcessTaskRunner is initialized:
this.forkedProcessTaskRunner.onBeforeCleanup(() => {
  this.recordContinuousTaskStatsSync();
});

// Add new method to the class:
private recordContinuousTaskStatsSync() {
  if (this.recordedShutdownStats) {
    return;
  }
  this.recordedShutdownStats = true;
  this.cleaningUp = true;
  
  const continuousTaskIds = Array.from(this.runningContinuousTasks.keys());
  const runCommandsTaskIds = Array.from(this.runningRunCommandsTasks.keys());
  const allTaskIds = [...continuousTaskIds, ...runCommandsTaskIds];
  
  const results: TaskResult[] = [];
  for (const taskId of allTaskIds) {
    const task = this.taskGraph.tasks[taskId];
    if (task && this.completedTasks[taskId] === undefined) {
      task.endTime = Date.now();
      this.completedTasks[taskId] = 'success';
      results.push({ task, status: 'success', code: 0 });
    }
  }
  
  if (results.length > 0) {
    this.options.lifeCycle.endTasks(results, { groupId: 0 });
  }
}

// Add property to class:
private recordedShutdownStats = false;
```

## Steps to Apply

1. Clone the Nx repository:
   ```bash
   git clone https://github.com/nrwl/nx.git
   cd nx
   ```

2. Create a new branch:
   ```bash
   git checkout -b fix/continuous-tasks-stats
   ```

3. Navigate to the tasks-runner directory:
   ```bash
   cd packages/nx/src/tasks-runner
   ```

4. Edit `forked-process-task-runner.ts`:
   - Add `onBeforeCleanupCallback` property
   - Modify `cleanup()` to call the callback before killing processes
   - Add `onBeforeCleanup()` method

5. Edit `task-orchestrator.ts`:
   - Add `recordedShutdownStats` property
   - In `init()`, register the callback
   - Add `recordContinuousTaskStatsSync()` method

6. Build and test:
   ```bash
   npx nx run nx:build
   # Run relevant tests
   ```

7. Commit and push:
   ```bash
   git add .
   git commit -m "fix(core): record continuous task stats before process cleanup"
   git push origin fix/continuous-tasks-stats
   ```

## Testing

Create a test project with continuous tasks and verify:

1. Run `nx serve` (or similar continuous task)
2. Wait for tasks to start
3. Send SIGTERM (or Ctrl-C)
4. Verify that `postTasksExecution` receives all tasks including continuous ones

A reproduction repo is available at: `/Users/ccroom/Development/nx-playground`

## Reference Patch

The working pnpm patch is located at: `patches/nx@22.3.3.patch`
