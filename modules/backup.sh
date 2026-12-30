#!/usr/bin/env bash

# LinuxOps Backup and Recovery Module
# Maintainer: RuthIme
# Requirements: FR-013, FR-014
#
# FR-013: Timestamped backup creation
# FR-014: SHA-256 integrity verification
#
# FR-015 and FR-016 will be implemented separately.

# --------------------------------------------------
# 1. Validate configuration
# --------------------------------------------------

: "${BACKUP_SOURCE:?BACKUP_SOURCE is not configured}"
: "${BACKUP_DESTINATION:?BACKUP_DESTINATION is not configured}"
: "${BACKUP_RETENTION_DAYS:?BACKUP_RETENTION_DAYS is not configured}"

if [[ ! -d "$BACKUP_SOURCE" ]]; then
    printf 'ERROR: Backup source directory does not exist: %s\n' \
        "$BACKUP_SOURCE" >&2
    exit 1
fi

if [[ ! -d "$BACKUP_DESTINATION" ]]; then
    printf 'ERROR: Backup destination directory does not exist: %s\n' \
        "$BACKUP_DESTINATION" >&2
    exit 1
fi

# --------------------------------------------------
# 2. Define backup filenames
# --------------------------------------------------

BACKUP_TIMESTAMP="$(date +%Y%m%d-%H%M%S)" || {
    printf 'ERROR: Could not generate backup timestamp.\n' >&2
    exit 1
}

BACKUP_FILENAME="appdata-${BACKUP_TIMESTAMP}.tar.gz"

BACKUP_ARCHIVE="${BACKUP_DESTINATION%/}/${BACKUP_FILENAME}"
BACKUP_CHECKSUM="${BACKUP_ARCHIVE}.sha256"

# Protect existing archive and checksum paths.

if [[ -e "$BACKUP_ARCHIVE" || -L "$BACKUP_ARCHIVE" ]]; then
    printf 'ERROR: Backup archive already exists: %s\n' \
        "$BACKUP_ARCHIVE" >&2
    exit 1
fi

if [[ -e "$BACKUP_CHECKSUM" || -L "$BACKUP_CHECKSUM" ]]; then
    printf 'ERROR: Backup checksum already exists: %s\n' \
        "$BACKUP_CHECKSUM" >&2
    exit 1
fi

# Prevent normal redirection from overwriting files.
set -C

# --------------------------------------------------
# 3. Track temporary files and publication state
# --------------------------------------------------

BACKUP_TEMP_ARCHIVE=""
BACKUP_TEMP_CHECKSUM=""

ARCHIVE_PUBLISHED=0
CHECKSUM_PUBLISHED=0

# --------------------------------------------------
# 4. Cleanup function
# --------------------------------------------------

cleanup() {
    local original_status=$?

    # Remove temporary archive filename.
    if [[ -n "$BACKUP_TEMP_ARCHIVE" &&
          -f "$BACKUP_TEMP_ARCHIVE" &&
          ! -L "$BACKUP_TEMP_ARCHIVE" ]]; then

        if ! rm -- "$BACKUP_TEMP_ARCHIVE"; then
            printf 'ERROR: Temporary archive cleanup failed: %s\n' \
                "$BACKUP_TEMP_ARCHIVE" >&2
            original_status=1
        fi
    fi

    # Remove temporary checksum filename.
    if [[ -n "$BACKUP_TEMP_CHECKSUM" &&
          -f "$BACKUP_TEMP_CHECKSUM" &&
          ! -L "$BACKUP_TEMP_CHECKSUM" ]]; then

        if ! rm -- "$BACKUP_TEMP_CHECKSUM"; then
            printf 'ERROR: Temporary checksum cleanup failed: %s\n' \
                "$BACKUP_TEMP_CHECKSUM" >&2
            original_status=1
        fi
    fi

    # Report incomplete publication.
    if [[ "$ARCHIVE_PUBLISHED" -eq 1 &&
          "$CHECKSUM_PUBLISHED" -eq 0 ]]; then

        printf 'WARNING: Archive was published without a verified checksum.\n' >&2
        printf 'WARNING: Incomplete backup archive remains at: %s\n' \
            "$BACKUP_ARCHIVE" >&2

        original_status=1
    fi

    exit "$original_status"
}

trap cleanup EXIT

# --------------------------------------------------
# 5. Create temporary archive
# --------------------------------------------------

BACKUP_TEMP_ARCHIVE="$(
    mktemp "${BACKUP_DESTINATION%/}/.appdata-temp-XXXXXXXX"
)" || {
    printf 'ERROR: Could not create temporary backup archive.\n' >&2
    exit 1
}

# --------------------------------------------------
# 6. Create compressed archive
# --------------------------------------------------

if ! tar -czf - \
    -C "$(dirname "$BACKUP_SOURCE")" \
    "$(basename "$BACKUP_SOURCE")" \
    >| "$BACKUP_TEMP_ARCHIVE"; then

    printf 'ERROR: Backup archive creation failed.\n' >&2
    exit 1
fi

# --------------------------------------------------
# 7. Create temporary checksum file
# --------------------------------------------------

BACKUP_TEMP_CHECKSUM="$(
    mktemp "${BACKUP_DESTINATION%/}/.appdata-sha256-temp-XXXXXXXX"
)" || {
    printf 'ERROR: Could not create temporary checksum file.\n' >&2
    exit 1
}

# --------------------------------------------------
# 8. Calculate checksum before publication
# --------------------------------------------------

if ! sha256sum "$BACKUP_TEMP_ARCHIVE" > /dev/null; then
    printf 'ERROR: Temporary archive checksum calculation failed.\n' >&2
    exit 1
fi

# --------------------------------------------------
# 9. Publish archive safely
# --------------------------------------------------

if ! ln -- "$BACKUP_TEMP_ARCHIVE" "$BACKUP_ARCHIVE"; then
    printf 'ERROR: Backup archive publication failed.\n' >&2
    exit 1
fi

ARCHIVE_PUBLISHED=1

# --------------------------------------------------
# 10. Generate final checksum record
# --------------------------------------------------

if ! sha256sum "$BACKUP_ARCHIVE" >| "$BACKUP_TEMP_CHECKSUM"; then
    printf 'ERROR: Final checksum generation failed.\n' >&2
    exit 1
fi

# --------------------------------------------------
# 11. Verify published archive
# --------------------------------------------------

if ! sha256sum -c "$BACKUP_TEMP_CHECKSUM"; then
    printf 'ERROR: Backup integrity verification failed.\n' >&2
    exit 1
fi

# --------------------------------------------------
# 12. Publish checksum safely
# --------------------------------------------------

if ! ln -- "$BACKUP_TEMP_CHECKSUM" "$BACKUP_CHECKSUM"; then
    printf 'ERROR: Checksum publication failed.\n' >&2
    exit 1
fi

CHECKSUM_PUBLISHED=1

# --------------------------------------------------
# 13. Remove temporary filenames
# --------------------------------------------------

if ! rm -- "$BACKUP_TEMP_ARCHIVE"; then
    printf 'ERROR: Temporary archive cleanup failed.\n' >&2
    exit 1
fi

BACKUP_TEMP_ARCHIVE=""

if ! rm -- "$BACKUP_TEMP_CHECKSUM"; then
    printf 'ERROR: Temporary checksum cleanup failed.\n' >&2
    exit 1
fi

BACKUP_TEMP_CHECKSUM=""

# --------------------------------------------------
# 14. Report successful completion
# --------------------------------------------------

printf 'SUCCESS: Backup created and integrity verified.\n'
printf 'Archive: %s\n' "$BACKUP_ARCHIVE"
printf 'Checksum: %s\n' "$BACKUP_CHECKSUM"

exit 0
