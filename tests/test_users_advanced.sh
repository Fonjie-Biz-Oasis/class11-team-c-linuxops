#!/usr/bin/env bash
# shellcheck disable=SC2329

MODULE_PATH="modules/users.sh"
LOG_FILE="$HOME/users-practice/users.log"
TEST_USER="lab_auto_$$"
TEST_GROUP="labusers"

PASS=0
FAIL=0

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

test_no_sudo_access() {
    local output groups

    [[ "$CREATED_BY_TEST" -eq 1 ]] || return 1

    groups=$(id -nG "$TEST_USER") || return 1

    if grep -qw sudo <<< "$groups"; then
        echo "Unauthorized sudo group membership"
        return 1
    fi

    output=$(sudo -n env LC_ALL=C sudo -l -U "$TEST_USER" 2>&1)

    echo "Sudo output: $output"

    [[ "$output" == "User $TEST_USER is not allowed to run sudo on "* ]]
}


test_duplicate_user() {
    local original_uid output

    [[ "$CREATED_BY_TEST" -eq 1 ]] || return 1

    original_uid=$(id -u "$TEST_USER") || return 1

    output=$(bash "$MODULE_PATH" create "$TEST_USER" "$TEST_GROUP" </dev/null) || return 1

    echo "$output"

    [[ "$output" == *"already exists"* ]] &&
    [[ "$(id -u "$TEST_USER")" == "$original_uid" ]]
}

test_user_creation() {
    if id "$TEST_USER" >/dev/null 2>&1; then
        echo "Test account already exists. Aborting."
        return 1
    fi

    if printf 'y\n' | bash "$MODULE_PATH" create "$TEST_USER" "$TEST_GROUP"; then
        CREATED_BY_TEST=1
        id "$TEST_USER" >/dev/null 2>&1
    else
        return 1
    fi
}


CREATED_BY_TEST=0

cleanup() {
    if [[ "$CREATED_BY_TEST" -eq 1 && "$TEST_USER" == lab_auto_* ]]; then
        if id "$TEST_USER" >/dev/null 2>&1; then
            echo "Cleaning up test account: $TEST_USER"
            sudo userdel -r "$TEST_USER"
        fi
    fi
}

trap cleanup EXIT


test_group_membership() {
    [[ "$(id -gn "$TEST_USER")" == "$TEST_GROUP" ]]
}


test_user_lock() {
    [[ "$CREATED_BY_TEST" -eq 1 ]] || return 1

    printf 'y\n' | bash "$MODULE_PATH" lock "$TEST_USER" || return 1

    local status expires

    status=$(sudo env LC_ALL=C passwd -S "$TEST_USER") || return 1

    expires=$(sudo env LC_ALL=C chage -l "$TEST_USER") || return 1

    [[ "$(awk '{print $2}' <<< "$status")" == "L" ]] &&
    grep -Eq '^Account expires[[:space:]]*:[[:space:]]*Jan 02, 1970$' <<< "$expires"
}

test_repeated_lock() {
    [[ "$CREATED_BY_TEST" -eq 1 ]] || return 1

    local output

    output=$(bash "$MODULE_PATH" lock "$TEST_USER" </dev/null) || return 1

    [[ "$output" == *"already locked"* ]] || return 1

    test_user_lock
}


test_audit_log() {
    [[ -f "$LOG_FILE" ]] || return 1

    grep -Fq "Created user '$TEST_USER'" "$LOG_FILE" &&
    grep -Fq "Locked and expired account '$TEST_USER'" "$LOG_FILE" &&
    grep -Fq "User '$TEST_USER' already locked" "$LOG_FILE"
}

echo "======================================"
echo "LinuxOps Advanced User Management Tests"
echo "======================================"
echo "Test user: $TEST_USER"
echo "Test group: $TEST_GROUP"
echo

sudo -v || exit 1

run_test "FR-006: Create test user" test_user_creation

if [[ "$CREATED_BY_TEST" -eq 1 && "$FAIL" -eq 0 ]]; then

    run_test "FR-006: Verify group membership" test_group_membership

    run_test "FR-008: Prevent duplicate user" test_duplicate_user

    run_test "FR-008: Prevent unauthorized sudo" test_no_sudo_access

    run_test "FR-007: Lock user account" test_user_lock

    run_test "FR-007: Verify repeated locking" test_repeated_lock

    run_test "FR-009: Verify audit log" test_audit_log

else
    echo "User creation failed. Remaining tests skipped."
fi

echo
echo "======================================"
echo "Advanced Test Summary"
echo "======================================"
echo "Passed: $PASS"
echo "Failed: $FAIL"
echo "======================================"

if [[ "$FAIL" -eq 0 ]]; then
    exit 0
else
    exit 1
fi
