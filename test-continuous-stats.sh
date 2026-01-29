#!/bin/bash
# Test script for Nx continuous tasks stats bug reproduction
# 
# This tests whether the postTasksExecution plugin hook receives all continuous tasks
# after SIGINT is sent.
#
# Expected (with fix): Both app:build-watch and app:serve appear in taskResults
# Bug behavior (without fix): Tasks are missing from taskResults

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Nx Continuous Tasks Stats Bug Reproduction ==="
echo ""
echo "Testing postTasksExecution plugin hook receives all continuous tasks..."
echo ""

# Clean up previous stats
rm -f task-stats.json

# Run serve with timeout
# Note: Using SIGTERM rather than SIGINT because SIGINT goes to the whole 
# process group and child processes exit before the orchestrator can cleanup.
# SIGTERM allows graceful shutdown. In practice, Nx's TUI handles Ctrl+C specially.
echo "Starting 'nx serve app'..."
NX_DAEMON=false timeout --signal=TERM 4 npx nx serve app 2>&1 || true

echo ""
echo "Checking results..."
echo ""

# Check if stats file was created
if [ ! -f "task-stats.json" ]; then
  echo "❌ FAIL: task-stats.json not created"
  echo "   postTasksExecution was never called!"
  exit 1
fi

# Check if postTasksExecution was called
POST_TIME=$(jq -r '.postTasksExecutionTime // "null"' task-stats.json)
if [ "$POST_TIME" = "null" ]; then
  echo "❌ FAIL: postTasksExecution was not called"
  echo "   This indicates the bug where SIGINT causes immediate exit"
  echo "   before the orchestrator can complete cleanup."
  exit 1
fi

# Check for all expected tasks
ALL_RECORDED=$(jq -r '.summary.allTasksRecorded' task-stats.json)
MISSING=$(jq -r '.summary.missingTasks | join(", ")' task-stats.json)
PRESENT=$(jq -r '.summary.presentTasks | join(", ")' task-stats.json)
TOTAL=$(jq -r '.summary.totalTasks' task-stats.json)

echo "Tasks recorded in postTasksExecution:"
jq -r '.taskResults | to_entries[] | "  - \(.key): \(.value.status)"' task-stats.json

echo ""
if [ "$ALL_RECORDED" = "true" ]; then
  echo "✅ PASS: All $TOTAL continuous tasks properly recorded"
  echo "   Present: $PRESENT"
  exit 0
else
  echo "❌ FAIL: Some tasks are missing from postTasksExecution"
  echo "   Present: $PRESENT"
  echo "   Missing: $MISSING"
  exit 1
fi
