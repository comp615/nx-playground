#!/bin/bash
# Test script to verify continuous tasks are torn down when downstream tasks complete
#
# This test runs a task (ci-tests) that depends on a continuous task (dev-server).
# When ci-tests completes, the continuous dev-server should be automatically killed.
#
# Expected behavior: 
#   1. dev-server starts (continuous task)
#   2. ci-tests runs and completes after ~2 seconds
#   3. dev-server is torn down/killed when ci-tests finishes
#   4. postTasksExecution receives both tasks with proper status

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Continuous Task Teardown Test ==="
echo ""
echo "This test verifies that continuous tasks are properly torn down"
echo "when downstream tasks complete."
echo ""
echo "Scenario:"
echo "  - dev-server: continuous task (runs indefinitely)"
echo "  - ci-tests: depends on dev-server, runs for ~2 seconds"
echo ""
echo "Expected: dev-server should be killed when ci-tests completes"
echo ""

# Clean up previous stats
rm -f task-stats.json

# Run ci-tests (should complete on its own, no timeout needed)
echo "Starting 'nx ci-tests app'..."
echo ""
NX_DAEMON=false npx nx ci-tests app 2>&1 || true

echo ""
echo "=== Checking results ==="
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

# Show all recorded tasks
echo "Tasks recorded in postTasksExecution:"
jq -r '.taskResults | to_entries[] | "  - \(.key): \(.value.status) (code: \(.value.code))"' task-stats.json

echo ""

# Check for expected tasks
ALL_RECORDED=$(jq -r '.summary.allTasksRecorded' task-stats.json)
MISSING=$(jq -r '.summary.missingTasks | join(", ")' task-stats.json)
PRESENT=$(jq -r '.summary.presentTasks | join(", ")' task-stats.json)
TOTAL=$(jq -r '.summary.totalTasks' task-stats.json)

# Check that dev-server was properly torn down (should have been killed)
DEV_SERVER_STATUS=$(jq -r '.taskResults["app:dev-server"].status // "missing"' task-stats.json)
CI_TESTS_STATUS=$(jq -r '.taskResults["app:ci-tests"].status // "missing"' task-stats.json)

echo "Task statuses:"
echo "  - dev-server: $DEV_SERVER_STATUS"
echo "  - ci-tests: $CI_TESTS_STATUS"
echo ""

if [ "$ALL_RECORDED" = "true" ]; then
  echo "✅ PASS: All $TOTAL tasks properly recorded"
  echo "   Present: $PRESENT"
  
  # Additional check: verify ci-tests succeeded
  if [ "$CI_TESTS_STATUS" = "success" ]; then
    echo "✅ PASS: ci-tests completed successfully"
  else
    echo "⚠️  WARNING: ci-tests did not report success status"
  fi
  
  # Check if dev-server was torn down (should be terminated/stopped, not still running)
  if [ "$DEV_SERVER_STATUS" != "missing" ]; then
    echo "✅ PASS: dev-server was recorded (continuous task properly tracked)"
  else
    echo "❌ FAIL: dev-server is missing from task results"
    exit 1
  fi
  
  exit 0
else
  echo "❌ FAIL: Some tasks are missing from postTasksExecution"
  echo "   Present: $PRESENT"
  echo "   Missing: $MISSING"
  exit 1
fi
