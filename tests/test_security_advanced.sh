#!/usr/bin/env bash

set -u

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$ROOT_DIR/lib/common.sh"
source "$ROOT_DIR/modules/security.sh"

LOG_FILE=$(mktemp) || exit 1

trap 'rm -f -- "$LOG_FILE"' EXIT

echo "===== Advanced Security Tests ====="

getent() {
    if [[ "$1" == "passwd" ]]; then
        printf '%s\n' \
            'root:x:0:0:root:/root:/bin/bash' \
            'lab_unauthorized:x:0:1000:Test:/tmp:/bin/bash'
    else
        command getent "$@"
    fi
}

rc=0
security_check_uid0 || rc=$?

if [[ "$rc" == "$EXIT_CRIT" ]] &&
    grep -q 'Non-root UID 0 account: lab_unauthorized' "$LOG_FILE"; then
    echo "[PASS] Unauthorized UID 0 account detected"
else
    echo "[FAIL] Unauthorized UID 0 detection"
    exit 1
fi

unset -f getent

# Test 2: Simulate account lookup failure

getent() {
    return 1
}

rc=0
security_check_uid0 || rc=$?

if [[ "$rc" == "$EXIT_UNKNOWN" ]] &&
    grep -q 'Unable to check UID 0 accounts' "$LOG_FILE"; then
    echo "[PASS] Account lookup failure detected"
else
    echo "[FAIL] Account lookup failure detection"
    exit 1
fi

unset -f getent

# Test 3: Primary administrator group membership

getent() {
    case "$1" in
        passwd)
            printf '%s\n' \
                'root:x:0:0:root:/root:/bin/bash' \
                'lab_primary:x:1001:27:Test:/tmp:/bin/bash'
            ;;
        group)
            if [[ "$2" == "sudo" ]]; then
                echo "sudo:x:27:ubuntu"
            else
                return 2
            fi
            ;;
        *)
            return 1
            ;;
    esac
}

rc=0
security_check_admin_groups || rc=$?

if [[ "$rc" == "$EXIT_OK" ]] &&
    grep -q 'Members: lab_primary,ubuntu' "$LOG_FILE"; then
    echo "[PASS] Primary administrator group membership detected"
else
    echo "[FAIL] Primary administrator group membership detection"
    exit 1
fi

unset -f getent

# Test 4: World-writable file detection

TEST_DIR=$(mktemp -d) || exit 1

trap 'rm -f -- "$LOG_FILE"; rm -rf -- "$TEST_DIR"' EXIT

AUDIT_DIRS="$TEST_DIR"

touch "$TEST_DIR/insecure.txt" || exit 1

chmod 666 "$TEST_DIR/insecure.txt" || exit 1

rc=0
security_check_permissions || rc=$?

if [[ "$rc" == "$EXIT_CRIT" ]] &&
    grep -Fq "World-writable path: $TEST_DIR/insecure.txt" "$LOG_FILE"; then
    echo "[PASS] World-writable file detected"
else
    echo "[FAIL] World-writable file detection"
    exit 1
fi

echo "===== Test Summary ====="
echo "Passed: 4"
echo "Failed: 0"
