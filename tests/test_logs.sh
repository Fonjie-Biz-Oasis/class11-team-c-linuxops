#!/usr/bin/env bash
# tests/test_logs.sh — tests for "linuxops.sh logs rotate" (ticket #38, FR-038)
# Runs in a /tmp sandbox. Never touches the real log.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL="$ROOT/linuxops.sh"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

pass=0
fail=0

check() {
    local name="$1"
    shift
    if "$@"; then
        echo "PASS  $name"
        pass=$((pass + 1))
    else
        echo "FAIL  $name"
        fail=$((fail + 1))
    fi
}

setup() {
    rm -rf "$SANDBOX/logs" "$SANDBOX/archive"
    mkdir -p "$SANDBOX/logs"

    cat > "$SANDBOX/test.conf" <<CONF
LOG_FILE=$SANDBOX/logs/linuxops.log
LOG_ARCHIVE_DIR=$SANDBOX/archive
LOG_MAX_BYTES=1024
LOG_KEEP=5
CONF

    export LINUXOPS_CONFIG="$SANDBOX/test.conf"
}

LOG="$SANDBOX/logs/linuxops.log"

big_log() {
    head -c 2048 /dev/zero | tr '\0' 'x' > "$LOG"
}

archives() {
    find "$SANDBOX/archive" -maxdepth 1 \
        -name 'linuxops.log.*.gz' 2>/dev/null | wc -l
}

# 1. Small log: no rotation, exit 0
setup
echo "small" > "$LOG"
"$TOOL" logs rotate >/dev/null 2>&1
rc=$?
check "small log exits 0" test "$rc" -eq 0
check "small log makes no archive" test "$(archives)" -eq 0

# 2. Big log: rotated, gzip is valid, log emptied but still there
setup
big_log
"$TOOL" logs rotate >/dev/null 2>&1
rc=$?
check "big log exits 0" test "$rc" -eq 0
check "big log makes 1 archive" test "$(archives)" -eq 1
check "archive passes gzip -t" gzip -t "$SANDBOX"/archive/*.gz
check "log file still exists" test -f "$LOG"
check "log is now small" test "$(stat -c %s "$LOG")" -lt 1024

# 3. Log exactly at the limit: must rotate
setup
head -c 1024 /dev/zero | tr '\0' 'x' > "$LOG"
"$TOOL" logs rotate >/dev/null 2>&1
check "log at limit is rotated" test "$(archives)" -eq 1

# 4. Missing log: WARN, exit 1, no crash
setup
rm -f "$LOG"
out="$("$TOOL" logs rotate 2>&1)"
rc=$?
check "missing log exits 1" test "$rc" -eq 1
check "missing log says WARN" grep -q '\[WARN\]' <<< "$out"

# 5. Seven rapid rotations: exactly LOG_KEEP=5 archives remain
setup
for _ in 1 2 3 4 5 6 7; do
    big_log
    "$TOOL" logs rotate >/dev/null 2>&1
done
check "7 rotations keep 5 archives" test "$(archives)" -eq 5

# 6. Invalid command shape is refused
setup
"$TOOL" logs >/dev/null 2>&1
rc=$?
check "'logs' alone exits 64" test "$rc" -eq 64

echo
echo "Result: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
