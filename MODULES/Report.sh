#!/usr/bin/env bash

# LinuxOps - Consolidated Operational Report
# Engineer 6 - FR-021

set -Eeuo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

LOG_DIR="${LOG_DIR:-$PROJECT_ROOT/TESTS/fixtures/logs}"
ARCHIVE_DIR="${ARCHIVE_DIR:-$PROJECT_ROOT/TESTS/tmp/archives}"

source "$PROJECT_ROOT/LIB/output.sh"

generate_report() {
    local log_count
    local archive_count

    log_count=$(find "$LOG_DIR" -maxdepth 1 -type f -name '*.log' | wc -l | tr -d ' ')
    archive_count=$(find "$ARCHIVE_DIR" -maxdepth 1 -type f -name '*.gz' | wc -l | tr -d ' ')

    output_message INFO "CONSOLIDATED LINUXOPS REPORT"
    output_message INFO "Report generated: $(date '+%Y-%m-%d %H:%M:%S')"
    output_message INFO "Available log files: $log_count"
    output_message INFO "Compressed archives: $archive_count"
    output_message SUCCESS "Report generation completed."
}

generate_report
