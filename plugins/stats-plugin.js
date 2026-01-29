/**
 * NX Plugin that uses postTasksExecution to track and output task stats.
 * 
 * This plugin logs all task results after execution completes to verify that
 * continuous tasks are properly recorded when SIGINT is received.
 * 
 * Expected behavior (with fix): All tasks should appear in taskResults
 * Broken behavior: Some continuous tasks are missing from taskResults
 */

const fs = require('fs');
const path = require('path');

// Stats file to persist results (since console output may be lost during SIGINT)
const STATS_FILE = path.join(process.cwd(), 'task-stats.json');

/**
 * @type {import('nx/src/project-graph/plugins').PreTasksExecution}
 */
const preTasksExecution = async (options, context) => {
  console.log('\n[StatsPlugin] preTasksExecution called');
  console.log(`[StatsPlugin]   Command ID: ${context.id}`);
  console.log(`[StatsPlugin]   argv: ${context.argv.join(' ')}`);
  
  // Initialize stats file
  const stats = {
    commandId: context.id,
    argv: context.argv,
    preTasksExecutionTime: Date.now(),
    postTasksExecutionTime: null,
    taskResults: null,
    summary: null
  };
  
  fs.writeFileSync(STATS_FILE, JSON.stringify(stats, null, 2));
  console.log(`[StatsPlugin]   Stats file initialized: ${STATS_FILE}`);
};

/**
 * @type {import('nx/src/project-graph/plugins').PostTasksExecution}
 */
const postTasksExecution = async (options, context) => {
  console.log('\n');
  console.log('╔══════════════════════════════════════════════════════════════╗');
  console.log('║              [StatsPlugin] postTasksExecution                ║');
  console.log('╠══════════════════════════════════════════════════════════════╣');
  console.log(`║ Command ID: ${context.id}`.padEnd(65) + '║');
  console.log(`║ Start Time: ${new Date(context.startTime).toISOString()}`.padEnd(65) + '║');
  console.log(`║ End Time:   ${new Date(context.endTime).toISOString()}`.padEnd(65) + '║');
  console.log(`║ Duration:   ${context.endTime - context.startTime}ms`.padEnd(65) + '║');
  console.log('╠══════════════════════════════════════════════════════════════╣');
  
  const { taskResults } = context;
  const taskIds = Object.keys(taskResults);
  
  console.log(`║ Total Tasks in Results: ${taskIds.length}`.padEnd(65) + '║');
  console.log('╠══════════════════════════════════════════════════════════════╣');
  
  // List all tasks with their status
  for (const taskId of taskIds) {
    const result = taskResults[taskId];
    const status = result.status || 'unknown';
    const code = result.code !== undefined ? result.code : '?';
    console.log(`║   ${taskId}: ${status} (code: ${code})`.padEnd(65) + '║');
  }
  
  console.log('╠══════════════════════════════════════════════════════════════╣');
  
  // Check which tasks we expect vs what we got
  // Determine expected tasks based on what was run
  let expectedTasks;
  const argv = context.argv.join(' ');
  if (argv.includes('vite-app') && argv.includes('dev')) {
    // vite-app:dev - inferred from vite.config.ts, no dependencies
    expectedTasks = ['vite-app:dev'];
  } else if (argv.includes('vite-app') && argv.includes('watch-deps')) {
    // vite-app:watch-deps is inferred, depends on build-deps which runs build on deps
    expectedTasks = ['utils:build', 'core:build', 'vite-app:build-deps', 'vite-app:watch-deps'];
  } else if (argv.includes('serve')) {
    // serve depends on build-watch, which depends on task-a
    expectedTasks = ['app:task-a', 'app:build-watch', 'app:serve'];
  } else if (argv.includes('task-c')) {
    expectedTasks = ['app:task-a', 'app:task-b', 'app:task-c'];
  } else if (argv.includes('ci-tests')) {
    // ci-tests depends on dev-server (continuous)
    expectedTasks = ['app:dev-server', 'app:ci-tests'];
  } else if (argv.includes('s2s-tests')) {
    // s2s-tests depends on setup-s2s-environment (continuous with execSync)
    expectedTasks = ['app:setup-s2s-environment', 'app:s2s-tests'];
  } else {
    expectedTasks = ['app:build-watch', 'app:serve'];
  }
  const missingTasks = expectedTasks.filter(t => !taskIds.includes(t));
  const presentTasks = expectedTasks.filter(t => taskIds.includes(t));
  
  if (missingTasks.length === 0) {
    console.log('║ ✅ ALL EXPECTED TASKS PRESENT                                ║');
  } else {
    console.log('║ ❌ MISSING TASKS (BUG):'.padEnd(65) + '║');
    for (const taskId of missingTasks) {
      console.log(`║     - ${taskId}`.padEnd(65) + '║');
    }
  }
  
  console.log('╚══════════════════════════════════════════════════════════════╝');
  console.log('\n');
  
  // Persist stats to file
  const stats = {
    commandId: context.id,
    argv: context.argv,
    startTime: context.startTime,
    endTime: context.endTime,
    durationMs: context.endTime - context.startTime,
    postTasksExecutionTime: Date.now(),
    taskResults: Object.fromEntries(
      taskIds.map(id => [id, {
        status: taskResults[id].status,
        code: taskResults[id].code
      }])
    ),
    summary: {
      totalTasks: taskIds.length,
      taskIds: taskIds,
      expectedTasks: expectedTasks,
      presentTasks: presentTasks,
      missingTasks: missingTasks,
      allTasksRecorded: missingTasks.length === 0
    }
  };
  
  fs.writeFileSync(STATS_FILE, JSON.stringify(stats, null, 2));
  console.log(`[StatsPlugin] Stats written to: ${STATS_FILE}`);
};

module.exports = {
  name: 'stats-plugin',
  preTasksExecution,
  postTasksExecution
};
