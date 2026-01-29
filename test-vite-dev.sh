#!/bin/bash
# Test script for vite-app dev with TypeScript dependencies
# 
# This tests the vite dev server with continuous TS build:watch deps
#
# Expected: utils:build:watch, core:build:watch, and vite-app:dev appear in taskResults

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Vite App Dev Server Test ==="
echo ""
echo "Testing postTasksExecution plugin hook with Vite dev + TS deps..."
echo ""

# Clean up previous stats and reset daemon
rm -f task-stats.json
npx nx reset 2>/dev/null || true

# Run dev with timeout
echo "Starting 'nx dev vite-app'..."
NX_DAEMON=false timeout --signal=TERM 8 npx nx dev vite-app 2>&1 || true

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
  echo "✅ PASS: All $TOTAL tasks properly recorded"
  echo "   Present: $PRESENT"
  exit 0
else
  echo "❌ FAIL: Some tasks are missing from postTasksExecution"
  echo "   Present: $PRESENT"
  echo "   Missing: $MISSING"
  exit 1
fi
