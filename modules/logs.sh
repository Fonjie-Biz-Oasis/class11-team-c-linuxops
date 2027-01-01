#!/usr/bin/env bash

# modules/logs.sh — FR-038 log rotation

logs_main() {
    case "${1:-}" in
        rotate)
            logs_rotate
            ;;
        *)
            log ERROR logs "Usage: logs rotate"
            return "$EXIT_USAGE"
            ;;
    esac
}

logs_rotate() {
    require_config LOG_FILE LOG_ARCHIVE_DIR LOG_MAX_BYTES LOG_KEEP || return "$EXIT_CONFIG"
    require_int LOG_MAX_BYTES LOG_KEEP || return "$EXIT_CONFIG"

    if [[ ! -f "$LOG_FILE" ]]; then
        log WARN logs "Log file does not exist: $LOG_FILE"
        return "$EXIT_WARN"
    fi

    local size
    size="$(stat -c %s -- "$LOG_FILE")" || {
        log ERROR logs "Unable to read log file size."
        return "$EXIT_UNKNOWN"
    }

    # Rotate when the log reaches or exceeds the configured limit.
    if (( size < LOG_MAX_BYTES )); then
        log INFO logs "Log size is within the configured limit. No rotation needed."
        return "$EXIT_OK"
    fi

    mkdir -p -- "$LOG_ARCHIVE_DIR" || {
        log ERROR logs "Unable to create archive directory: $LOG_ARCHIVE_DIR"
        return "$EXIT_CRIT"
    }

    local timestamp archive
    timestamp="$(date '+%Y%m%d-%H%M%S')"
    archive="$LOG_ARCHIVE_DIR/$(basename -- "$LOG_FILE").${timestamp}.gz"

    # Two rotations in the same second: add -1, -2 ... so nothing is overwritten.
    local n=1 base="$archive"
    while [[ -e "$archive" ]]; do
        archive="${base%.gz}-$n.gz"
        n=$((n + 1))
    done

    if ! gzip -c -- "$LOG_FILE" > "$archive"; then
        rm -f -- "$archive"
        log ERROR logs "Failed to compress log file."
        return "$EXIT_CRIT"
    fi

    if ! : > "$LOG_FILE"; then
        log ERROR logs "Archive created, but unable to empty the original log."
        return "$EXIT_CRIT"
    fi

    log OK logs "Log rotated successfully: $archive"

    # Retain only the newest LOG_KEEP archives.
    local archives_to_remove
    archives_to_remove=$(
        find "$LOG_ARCHIVE_DIR" -maxdepth 1 -type f \
            -name "$(basename -- "$LOG_FILE").*.gz" \
            -print |
        while IFS= read -r file; do
            printf '%s %s\n' "$(stat -c '%Y' "$file")" "$file"
        done |
        sort -rn |
        tail -n "+$((LOG_KEEP + 1))" |
        cut -d ' ' -f 2-
    )

    if [[ -n "$archives_to_remove" ]]; then
        while IFS= read -r archive_to_remove; do
            [[ -n "$archive_to_remove" ]] || continue
            rm -f -- "$archive_to_remove" || {
                log WARN logs "Unable to remove old archive: $archive_to_remove"
            }
        done <<< "$archives_to_remove"
    fi

    log INFO logs "Archive retention completed. Maximum archives: $LOG_KEEP"
    return "$EXIT_OK"
}
