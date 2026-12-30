#!/usr/bin/env bash

# LinuxOps Backup and Recovery Module
# Maintainer: RuthIme
# Requirements: FR-013, FR-014, FR-015, FR-016
# Verify that the required backup configuration is available.
: "${BACKUP_SOURCE:?BACKUP_SOURCE is not configured}"
: "${BACKUP_DESTINATION:?BACKUP_DESTINATION is not configured}"
: "${BACKUP_RETENTION_DAYS:?BACKUP_RETENTION_DAYS is not configured}"
# Check that the configured backup source is a directory.
if [[ ! -d "$BACKUP_SOURCE" ]]; then
    printf 'ERROR: Backup source directory does not exist: %s\n' "$BACKUP_SOURCE" >&2
    exit 1
fi
# Check that the configured backup destination is a directory.
if [[ ! -d "$BACKUP_DESTINATION" ]]; then
    printf 'ERROR: Backup destination directory does not exist: %s\n' "$BACKUP_DESTINATION" >&2
    exit 1
fi
# Generate a timestamp for the backup filename.
BACKUP_TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
# Define the backup archive filename.
BACKUP_FILENAME="appdata-${BACKUP_TIMESTAMP}.tar.gz"
BACKUP_ARCHIVE="${BACKUP_DESTINATION%/}/${BACKUP_FILENAME}"
# Prevent accidental reuse of an existing backup path.
if [[ -e "$BACKUP_ARCHIVE" || -L "$BACKUP_ARCHIVE" ]]; then
    printf 'ERROR: Backup archive path already exists: %s\n' "$BACKUP_ARCHIVE" >&2
    exit 1
fi
# Prevent output redirection from overwriting an existing file.
set -C

# Create a unique temporary archive in the backup destination.
BACKUP_TEMP_ARCHIVE="$(mktemp "${BACKUP_DESTINATION%/}/.appdata-temp-XXXXXXXX")" || {
    printf 'ERROR: Could not create temporary backup archive.\n' >&2
    exit 1
}

# Create the compressed backup archive safely.
if tar -czf - -C "$(dirname "$BACKUP_SOURCE")" \
    "$(basename "$BACKUP_SOURCE")" >| "$BACKUP_TEMP_ARCHIVE"; then

    # Publish the completed archive without overwriting an existing file.
    if ln -- "$BACKUP_TEMP_ARCHIVE" "$BACKUP_ARCHIVE"; then

        # Remove the temporary filename after successful publication.
        if rm -- "$BACKUP_TEMP_ARCHIVE"; then
            printf 'SUCCESS: Backup created: %s\n' "$BACKUP_ARCHIVE"
        else
            printf 'ERROR: Backup published, but temporary archive cleanup failed: %s\n' "$BACKUP_TEMP_ARCHIVE" >&2
            exit 1
        fi

    else
        printf 'ERROR: Could not publish backup archive: %s\n' "$BACKUP_ARCHIVE" >&2

        # Clean up the unpublished temporary archive.
        if [[ -f "$BACKUP_TEMP_ARCHIVE" && ! -L "$BACKUP_TEMP_ARCHIVE" ]]; then
            rm -- "$BACKUP_TEMP_ARCHIVE"
        fi

        exit 1
    fi

else
    printf 'ERROR: Backup creation failed. Removing incomplete temporary archive.\n' >&2

    # Remove only the temporary archive created by this operation.
    if [[ -f "$BACKUP_TEMP_ARCHIVE" && ! -L "$BACKUP_TEMP_ARCHIVE" ]]; then
        rm -- "$BACKUP_TEMP_ARCHIVE"
    fi

    exit 1
fi