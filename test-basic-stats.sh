#!/bin/bash
# Test script for Nx basic (non-continuous) dependent tasks stats
# 
# This tests whether the postTasksExecution plugin hook receives all tasks
# when running 3 dependent tasks: task-a -> task-b -> task-c
#
# Expected: All 3 tasks appear in taskResults with success status

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Nx Basic Dependent Tasks Stats Test ==="
echo ""
echo "Testing postTasksExecution plugin hook receives all dependent tasks..."
echo "Chain: task-a -> task-b -> task-c"
echo ""

# Clean up previous stats
rm -f task-stats.json

# Run task-c which depends on task-b which depends on task-a
echo "Starting 'nx run app:task-c'..."
NX_DAEMON=false npx nx run app:task-c 2>&1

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
EXPECTED_TASKS=("app:task-a" "app:task-b" "app:task-c")
TASK_IDS=$(jq -r '.summary.taskIds[]' task-stats.json 2>/dev/null || echo "")

echo "Tasks recorded in postTasksExecution:"
jq -r '.taskResults | to_entries[] | "  - \(.key): \(.value.status)"' task-stats.json

echo ""

MISSING=""
for task in "${EXPECTED_TASKS[@]}"; do
  if ! echo "$TASK_IDS" | grep -q "^${task}$"; then
    MISSING="$MISSING $task"
  fi
done

TOTAL=$(jq -r '.summary.totalTasks' task-stats.json)

if [ -z "$MISSING" ]; then
  echo "✅ PASS: All $TOTAL dependent tasks properly recorded"
  exit 0
else
  echo "❌ FAIL: Some tasks are missing from postTasksExecution"
  echo "   Missing:$MISSING"
  exit 1
fi
