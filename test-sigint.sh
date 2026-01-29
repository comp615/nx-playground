#!/bin/bash
# Test SIGINT handling for continuous tasks
#
# Sends SIGINT to just the Nx process (not the process group)

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Nx SIGINT Test ==="
echo ""

# Clean up previous stats
rm -f task-stats.json

# Start nx in background and capture PID
echo "Starting 'nx serve app' in background..."
NX_DAEMON=false npx nx serve app &
NX_PID=$!

echo "Nx PID: $NX_PID"

# Wait for tasks to start
sleep 3

# Send SIGINT to just the nx process (not process group)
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
  echo "   (This is the bug - SIGINT causes exit before cleanup)"
else
  echo "✅ postTasksExecution was called"
  echo ""
  echo "Tasks recorded:"
  jq -r '.taskResults | to_entries[] | "  - \(.key): \(.value.status)"' task-stats.json
fi
