#!/usr/bin/env bash

# LinuxOps Toolkit - Monitoring Tests
# Author: Abdoul
# Ticket: #8

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MONITOR="$PROJECT_DIR/modules/monitoring.sh"

# Create a temporary test directory
TEST_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEST_DIR"' EXIT

# Create a valid test configuration
cat > "$TEST_DIR/monitoring.conf" <<'EOF'
CPU_WARNING=80
CPU_CRITICAL=90
MEMORY_WARNING=80
MEMORY_CRITICAL=90
DISK_WARNING=80
DISK_CRITICAL=90
EOF

# Positive test
echo "Running positive monitoring test..."

output=$(LINUXOPS_CONFIG="$TEST_DIR/monitoring.conf" bash "$MONITOR")

for expected in \
    "Hostname:" \
    "CPU Usage:" \
    "Memory Usage:" \
    "Disk Usage:" \
    "CPU Status:" \
    "Memory Status:" \
    "Disk Status:" \
    "Recommended Actions"
do
    if ! grep -Fq "$expected" <<< "$output"; then
        echo "FAIL: Missing $expected"
        exit 1
    fi
done

echo "PASS: Valid health report generated"

# Negative test function
expect_config_failure() {
    local config="$1"
    local description="$2"
    local result
    local exit_code=0

    result=$(LINUXOPS_CONFIG="$config" bash "$MONITOR" 2>&1) || exit_code=$?

    if [[ "$exit_code" -ne 78 ]]; then
        echo "FAIL: $description"
        echo "Expected exit code 78, received $exit_code"
        exit 1
    fi

    if ! grep -Fq "ERROR:" <<< "$result"; then
        echo "FAIL: Missing error message"
        exit 1
    fi

    echo "PASS: $description"
}

echo "Running negative monitoring tests..."

# Test 1: Missing configuration file
expect_config_failure \
    "$TEST_DIR/missing.conf" \
    "Missing configuration rejected"

# Test 2: Invalid CPU thresholds
sed 's/^CPU_WARNING=.*/CPU_WARNING=95/' \
    "$TEST_DIR/monitoring.conf" > "$TEST_DIR/invalid-cpu.conf"

expect_config_failure \
    "$TEST_DIR/invalid-cpu.conf" \
    "Invalid CPU thresholds rejected"

# Test 3: Invalid memory thresholds
sed 's/^MEMORY_WARNING=.*/MEMORY_WARNING=abc/' \
    "$TEST_DIR/monitoring.conf" > "$TEST_DIR/invalid-memory.conf"

expect_config_failure \
    "$TEST_DIR/invalid-memory.conf" \
    "Invalid memory thresholds rejected"

# Test 4: Invalid disk thresholds
sed 's/^DISK_CRITICAL=.*/DISK_CRITICAL=150/' \
    "$TEST_DIR/monitoring.conf" > "$TEST_DIR/invalid-disk.conf"

expect_config_failure \
    "$TEST_DIR/invalid-disk.conf" \
    "Invalid disk thresholds rejected"

echo "All negative tests passed"

# Repeat-run tests
echo "Running repeat-run monitoring tests..."

# Record configuration checksum before execution
checksum_before=$(sha256sum "$TEST_DIR/monitoring.conf")

# Execute monitoring twice
for run in 1 2; do
    if LINUXOPS_CONFIG="$TEST_DIR/monitoring.conf" \
        bash "$MONITOR" > "$TEST_DIR/run${run}.txt"; then
        echo "PASS: Monitoring execution $run"
    else
        echo "FAIL: Monitoring execution $run"
        exit 1
    fi

    for resource in CPU Memory Disk; do
        if ! grep -Eq "^${resource} Status: (OK|WARNING|CRITICAL)$" \
            "$TEST_DIR/run${run}.txt"; then
            echo "FAIL: Missing or invalid $resource status"
            exit 1
        fi
    done
done

# Verify configuration was not modified
checksum_after=$(sha256sum "$TEST_DIR/monitoring.conf")

if [[ "$checksum_before" != "$checksum_after" ]]; then
    echo "FAIL: Configuration file was modified"
    exit 1
fi

echo "PASS: Configuration file remains unchanged"
echo "PASS: Repeated executions generated valid reports"
echo "All repeat-run tests passed"


# Deterministic threshold tests
echo "Running deterministic threshold tests..."

# shellcheck source=modules/monitoring.sh
source "$MONITOR"

export LC_ALL=C

expect_health_status() {
    local usage="$1"
    local expected="$2"
    local actual

    actual=$(classify_health "$usage" 80 90)

    if [[ "$actual" != "$expected" ]]; then
        echo "FAIL: Usage ${usage}%"
        echo "Expected: $expected"
        echo "Actual: $actual"
        exit 1
    fi

    echo "PASS: Usage ${usage}% -> $actual"
}

expect_health_status 0 OK
expect_health_status 50 OK
expect_health_status 79 OK
expect_health_status 79.9 OK
expect_health_status 80 WARNING
expect_health_status 85 WARNING
expect_health_status 89.9 WARNING
expect_health_status 90 CRITICAL
expect_health_status 95 CRITICAL
expect_health_status 100 CRITICAL

echo "All deterministic threshold tests passed"
echo "All monitoring tests passed"
