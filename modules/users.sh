#!/usr/bin/env bash

# Module configuration
MODULE="users"
USER_PREFIX="lab_"
DEFAULT_USER_GROUP="labusers"
LOG_FILE="$HOME/users-practice/users.log"

# Exit codes
EXIT_OK=0
EXIT_WARN=1
EXIT_CRIT=2
EXIT_USAGE=3

# Audit logging function
log() {
    local level="$1"
    local module="$2"
    local message="$3"
    local timestamp

    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    printf '%s [%s] [%s] %s\n' \
        "$timestamp" "$level" "$module" "$message" |
        tee -a "$LOG_FILE"
}

# Confirmation function
confirm() {
    local answer

    read -r -p "$1 [y/N]: " answer || return 1

    case "$answer" in
        y|Y|yes|YES)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# Username validation function
validate_username() {
    local name="$1"

    [[ "$name" == "${USER_PREFIX}"* ]] || return 1

    [[ "$name" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]
}

# Group validation function
validate_group() {
    local group="$1"

    [[ "$group" == "$DEFAULT_USER_GROUP" ]]
}

# Create user function
user_create() {
    local name="${1:-}"
    local group="${2:-$DEFAULT_USER_GROUP}"

    # Validate username
    if ! validate_username "$name"; then
        log ERROR "$MODULE" "Invalid username"
        return "$EXIT_USAGE"
    fi

    # Validate group
    if ! validate_group "$group"; then
        log ERROR "$MODULE" "Group is not approved"
        return "$EXIT_CRIT"
    fi

    # Prevent duplicate accounts
    if id "$name" &>/dev/null; then
        log WARN "$MODULE" "User '$name' already exists"
        return "$EXIT_OK"
    fi

    # Check whether group exists
    if ! getent group "$group" >/dev/null; then
        log ERROR "$MODULE" "Group does not exist"
        return "$EXIT_CRIT"
    fi

    # Ask for confirmation
    if ! confirm "Create user '$name' in group '$group'?"; then
        log INFO "$MODULE" "Operation cancelled"
        return "$EXIT_WARN"
    fi

    # Create the account
    if sudo useradd --create-home \
        --gid "$group" \
        --shell /bin/bash "$name"; then

        log OK "$MODULE" "Created user '$name' in group '$group'"
        return "$EXIT_OK"
    else
        log ERROR "$MODULE" "Failed to create user '$name'"
        return "$EXIT_CRIT"
    fi
}

# Main function
users_main() {
    local sub="${1:-}"

    case "$sub" in
        create)
            shift

            if [[ $# -lt 1 || $# -gt 2 ]]; then
                echo "Usage: users.sh create <username> [group]"
                return "$EXIT_USAGE"
            fi

            user_create "$@"
            ;;
        *)
            echo "Usage: users.sh create <username> [group]"
            return "$EXIT_USAGE"
            ;;
    esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    users_main "$@"
fi
