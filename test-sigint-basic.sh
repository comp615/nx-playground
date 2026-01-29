#!/bin/bash
# Test SIGINT handling for non-continuous (deterministic) tasks
#
# Sends SIGINT to just the Nx process while running task-c chain

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Nx SIGINT Test (Deterministic Tasks) ==="
echo ""

# Clean up previous stats
rm -f task-stats.json

# Start nx in background and capture PID
echo "Starting 'nx run app:task-c' in background..."
NX_DAEMON=false npx nx run app:task-c &
NX_PID=$!

echo "Nx PID: $NX_PID"

# Wait for pre-execution and first task to start
sleep 1.2

# Send SIGINT to just the nx process
echo "Sending SIGINT to PID $NX_PID..."
kill -INT $NX_PID

# Wait for process to exit
wait $NX_PID 2>/dev/null || true

echo ""
echo "=== Results ==="

if [ ! -f "task-stats.json" ]; then
  echo "❌ FAIL: task-stats.json not created"
  exit 1
fi

POST_TIME=$(jq -r '.postTasksExecutionTime // "null"' task-stats.json)
if [ "$POST_TIME" = "null" ]; then
  echo "❌ FAIL: postTasksExecution was NOT called"
else
  echo "✅ postTasksExecution was called"
  echo ""
  echo "Tasks recorded:"
  jq -r '.taskResults | to_entries[] | "  - \(.key): \(.value.status)"' task-stats.json
fi
