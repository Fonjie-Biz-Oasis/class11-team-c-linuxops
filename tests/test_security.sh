#!/usr/bin/env bash

set -u

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

TEST_DIR=$(mktemp -d) || exit 1
TEST_CONFIG="$TEST_DIR/linuxops.conf"
TEST_LOG="$TEST_DIR/security.log"
AUDIT_PATH="$TEST_DIR/audit"

PASSED=0
FAILED=0

trap 'rm -rf -- "$TEST_DIR"' EXIT

mkdir -p "$AUDIT_PATH/insecure" || exit 1

cp "$ROOT_DIR/config/linuxops.conf.example" \
    "$TEST_CONFIG" || exit 1

sed -i "s|^LOG_FILE=.*|LOG_FILE=$TEST_LOG|" \
    "$TEST_CONFIG"

sed -i "s|^AUDIT_DIRS=.*|AUDIT_DIRS=$AUDIT_PATH|" \
    "$TEST_CONFIG"

check_result() {
    local description="$1"
    local expected="$2"
    local actual="$3"

    if [[ "$expected" == "$actual" ]]; then
        echo "[PASS] $description"
        PASSED=$((PASSED + 1))
    else
        echo "[FAIL] $description"
        echo "Expected: $expected, Actual: $actual"
        FAILED=$((FAILED + 1))
    fi
}

run_audit() {
    LINUXOPS_CONFIG="$TEST_CONFIG" \
        "$ROOT_DIR/linuxops.sh" security
}

echo "===== LinuxOps Security Tests ====="
date

# Test 1: Bash syntax
bash -n "$ROOT_DIR/modules/security.sh"
check_result "Bash syntax validation" 0 "$?"

# Test 2: ShellCheck
shellcheck "$ROOT_DIR/modules/security.sh"
check_result "ShellCheck validation" 0 "$?"

# Test 3: Safe permissions
chmod 750 "$AUDIT_PATH/insecure"
run_audit
check_result "Safe directory" 0 "$?"

# Test 4: Risky permissions
chmod 777 "$AUDIT_PATH/insecure"
run_audit
check_result "World-writable directory" 2 "$?"

# Restore safe permissions
chmod 750 "$AUDIT_PATH/insecure"

# Test 5: Missing directory
sed -i "s|^AUDIT_DIRS=.*|AUDIT_DIRS=$TEST_DIR/missing|" \
    "$TEST_CONFIG"

run_audit
check_result "Missing directory" 3 "$?"

# Restore configuration
sed -i "s|^AUDIT_DIRS=.*|AUDIT_DIRS=$AUDIT_PATH|" \
    "$TEST_CONFIG"

# Test 6: Repeat-run
run_audit
check_result "Repeat-run first attempt" 0 "$?"

run_audit
check_result "Repeat-run second attempt" 0 "$?"

# Test 8: Verify permissions remain unchanged
PERMISSIONS=$(stat -c '%a' "$AUDIT_PATH/insecure")
check_result "Permissions unchanged" 750 "$PERMISSIONS"

# Test 9: Successful audit logging
grep -q 'Security audit passed' "$TEST_LOG"
check_result "Successful audit logging" 0 "$?"

# Test 10: Critical audit logging
grep -q 'Security risks detected' "$TEST_LOG"
check_result "Critical audit logging" 0 "$?"

# Test 11: Incomplete audit logging
grep -q 'Security audit incomplete' "$TEST_LOG"
check_result "Incomplete audit logging" 0 "$?"

echo
echo "===== Test Summary ====="
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if (( FAILED > 0 )); then
    exit 1
fi

exit 0
