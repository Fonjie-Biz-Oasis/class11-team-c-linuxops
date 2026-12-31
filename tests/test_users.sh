#!/usr/bin/env bash

MODULE_PATH="modules/users.sh"

PASS=0
FAIL=0

# Function to run each test
run_test() {
    local description="$1"
    shift

    if "$@"; then
        echo "[PASS] $description"
        PASS=$((PASS + 1))
    else
        echo "[FAIL] $description"
        FAIL=$((FAIL + 1))
    fi
}

# Function to check expected exit codes
# shellcheck disable=SC2329
expect_exit() {
    local expected="$1"
    shift
    "$@" >/dev/null 2>&1
    local actual=$?

    [[ "$actual" -eq "$expected" ]]
}

echo "================================"
echo "LinuxOps User Management Tests"
echo "================================"

# Test 1: Syntax check
run_test "Bash syntax check" \
    bash -n "$MODULE_PATH"

# Test 2: ShellCheck
run_test "ShellCheck" \
    shellcheck "$MODULE_PATH"

# Test 3: Invalid username
run_test "Reject invalid username" \
    expect_exit 3 bash "$MODULE_PATH" create frank labusers

# Test 4: Unauthorized group
run_test "Reject unauthorized group" \
    expect_exit 2 bash "$MODULE_PATH" create lab_frank sudo

# Test 5: Duplicate account
run_test "Handle duplicate account" \
    expect_exit 0 bash "$MODULE_PATH" create lab_frank labusers

# Test 6: Nonexistent account
run_test "Reject nonexistent account" \
    expect_exit 2 bash "$MODULE_PATH" lock lab_nonexistent

# Test 7: Repeated account locking
run_test "Handle already locked account" \
    expect_exit 0 bash "$MODULE_PATH" lock lab_frank

# Test 8: Missing arguments
run_test "Reject missing arguments" \
    expect_exit 3 bash "$MODULE_PATH" create

# Test summary
echo "================================"
echo "Passed: $PASS"
echo "Failed: $FAIL"
echo "================================"

if [[ "$FAIL" -gt 0 ]]; then
    exit 1
fi

exit 0

