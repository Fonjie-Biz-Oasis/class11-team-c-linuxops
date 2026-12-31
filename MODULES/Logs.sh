#!/usr/bin/env bash

# LinuxOps - Operational Log Management
# Engineer 6 - FR-020
# Team Class 11 - Team C

set -Eeuo pipefail

# Default test configuration
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

LOG_DIR="${LOG_DIR:-$PROJECT_ROOT/TESTS/fixtures/logs}"
ARCHIVE_DIR="${ARCHIVE_DIR:-$PROJECT_ROOT/TESTS/tmp/archives}"
RETENTION_DAYS="${RETENTION_DAYS:-30}"

source "$PROJECT_ROOT/LIB/output.sh"

# Display standardized messages
log_message() {
    output_message "$1" "$2"
}
# Validate configuration
validate_config() {
    if [[ -z "$LOG_DIR" || -z "$ARCHIVE_DIR" ]]; then
        log_message "FAILURE" "Log and archive directories must be configured."
        return 1
    fi

    if [[ ! -d "$LOG_DIR" ]]; then
        log_message "FAILURE" "Configured log directory does not exist."
        return 1
    fi

    if [[ "$RETENTION_DAYS" =~ ^[0-9]+$ ]] &&
       (( RETENTION_DAYS > 0 )); then
        :
    else
        log_message "FAILURE" "Retention days must be a positive integer."
        return 1
    fi
}



# Archive eligible log files
archive_logs() {
    validate_config || return 1

    mkdir -p -- "$ARCHIVE_DIR" || {
        log_message "FAILURE" "Unable to create archive directory."
        return 1
        }    
    local archived=0

    while IFS= read -r -d '' logfile; do
        local filename
        filename=$(basename -- "$logfile")

        local archive_file
        archive_file=$(mktemp "$ARCHIVE_DIR/${filename}.XXXXXX") || {
            log_message "FAILURE" "Could not create archive file for $filename"
            return 1
        }

        if gzip -c -- "$logfile" > "$archive_file"; then
            if mv -- "$archive_file" "$archive_file.gz"; then
                rm -- "$logfile" || { log_message "FAILURE" "Could not remove original $filename"; return 1; }
                log_message "SUCCESS" "Rotated $filename"
                archived=$((archived + 1))
            else
                rm -f -- "$archive_file"
                log_message "FAILURE" "Could not finalize archive for $filename"
                return 1
            fi
        else
            rm -f -- "$archive_file"
            log_message "FAILURE" "Could not archive $filename"
            return 1
        fi

    done < <(
        find "$LOG_DIR" -maxdepth 1 -type f \
            -name '*.log' -mtime +"$RETENTION_DAYS" -print0
    )

    log_message "SUCCESS" "Archive operation completed. Files archived: $archived"
}
list_logs() {
    if [[ -z "$LOG_DIR" || ! -d "$LOG_DIR" ]]; then
        log_message "WARNING" "Log directory is missing or not configured."
        return 0
    fi

    find "$LOG_DIR" -maxdepth 1 -type f -name "*.log" -print | while IFS= read -r logfile; do output_message INFO "Log file: $logfile"; done
}

# Main module entry point
main() {
    local action="${1:-}"

    case "$action" in
        archive)
            archive_logs
            ;;
        list)
            list_logs
            ;;
        *)
            echo "Usage: $0 {archive|list}"
            return 1
            ;;
    esac
}

# Execute only when run directly, not when sourced by another script.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi

