#!/usr/bin/env bash

# LinuxOps Security Module
# Engineer 2: Identity and Access Engineer
# FR-023: Audit admin accounts and risky permissions

  security_check_uid0() {
    local accounts risky_accounts account

    if ! accounts=$(getent passwd); then
        log WARN security "[UNKNOWN] Unable to check UID 0 accounts"
        return "$EXIT_UNKNOWN"
    fi

    if ! risky_accounts=$(awk -F: \
        '$3 == 0 && $1 != "root" {print $1}' \
        <<< "$accounts"); then
        log WARN security "[UNKNOWN] Unable to process accounts"
        return "$EXIT_UNKNOWN"
    fi

    if [[ -n "$risky_accounts" ]]; then
        while IFS= read -r account; do
            log ERROR security "[CRIT] Non-root UID 0 account: $account"
        done <<< "$risky_accounts"

        return "$EXIT_CRIT"
    fi

    log INFO security "[OK] No non-root UID 0 accounts found"
    return "$EXIT_OK"
}

security_check_admin_groups() {
    local group group_info members gid
    local accounts primary_members all_members rc
    local result="$EXIT_OK"

    if ! accounts=$(getent passwd); then
        log WARN security "[UNKNOWN] Unable to retrieve accounts"
        return "$EXIT_UNKNOWN"
    fi

    for group in sudo wheel admin; do

        rc=0
        group_info=$(getent group "$group") || rc=$?

        if (( rc == 2 )); then
            log INFO security "[INFO] Group $group not found"
            continue
        elif (( rc != 0 )); then
            log WARN security "[UNKNOWN] Unable to check group $group"
            result="$EXIT_UNKNOWN"
            continue
        fi

        gid=$(cut -d: -f3 <<< "$group_info")
        members=$(cut -d: -f4 <<< "$group_info")

        primary_members=$(awk -F: -v gid="$gid" \
            '$4 == gid {print $1}' <<< "$accounts")

        all_members=$(printf '%s\n' "$members" "$primary_members" |
            tr ',' '\n' |
            sed '/^$/d' |
            sort -u |
            paste -sd ',' -)

        log INFO security "[INFO] Admin group: $group"
        log INFO security "[INFO] Members: ${all_members:-None}"

    done

    log INFO security "[INFO] Known: approved lab admin (ubuntu)"

    return "$result"
}
security_check_permissions() {
    local dir risky_paths path scan_rc
    local result="$EXIT_OK"
    local -a audit_dirs=()

    if [[ -z "${AUDIT_DIRS:-}" ]]; then
        log WARN security "[UNKNOWN] AUDIT_DIRS is not configured"
        return "$EXIT_UNKNOWN"
    fi

    read -r -a audit_dirs <<< "$AUDIT_DIRS"

    if (( ${#audit_dirs[@]} == 0 )); then
        log WARN security "[UNKNOWN] No audit directories configured"
        return "$EXIT_UNKNOWN"
    fi

    for dir in "${audit_dirs[@]}"; do

        if [[ ! -d "$dir" ]]; then
            log WARN security "[UNKNOWN] Directory not found: $dir"
            result="$EXIT_UNKNOWN"
            continue
        fi

        scan_rc=0

        risky_paths=$(find "$dir" -xdev \
            \( -type f -o -type d \) \
            -perm -0002) || scan_rc=$?

        if [[ -n "$risky_paths" ]]; then

            while IFS= read -r path; do
                log ERROR security "[CRIT] World-writable path: $path"
            done <<< "$risky_paths"

            if [[ "$result" != "$EXIT_UNKNOWN" ]]; then
                result="$EXIT_CRIT"
            fi
        fi

        if (( scan_rc != 0 )); then
            log WARN security "[UNKNOWN] Unable to complete scan: $dir"
            result="$EXIT_UNKNOWN"

        elif [[ -z "$risky_paths" ]]; then
            log INFO security "[OK] No world-writable paths in $dir"
        fi

    done

    return "$result"
}

security_main() {
    local result="$EXIT_OK"
    local rc

    echo "===== LinuxOps Security Audit ====="

    rc="$EXIT_OK"
    security_check_uid0 || rc=$?
    if (( rc > result )); then
        result=$rc
    fi

    rc="$EXIT_OK"
    security_check_admin_groups || rc=$?
    if (( rc > result )); then
        result=$rc
    fi

    rc="$EXIT_OK"
    security_check_permissions || rc=$?
    if (( rc > result )); then
        result=$rc
    fi

    echo "===== Security Audit Summary ====="

    case "$result" in
        "$EXIT_OK")
            echo "[OK] All security checks passed"
            log INFO security "Security audit passed"
            ;;
        "$EXIT_CRIT")
            echo "[CRIT] Security risks detected"
            log ERROR security "Security risks detected"
            ;;
        "$EXIT_UNKNOWN")
            echo "[UNKNOWN] Security audit incomplete"
            log WARN security "Security audit incomplete"
            ;;
        *)
            log WARN security "[UNKNOWN] Unexpected audit result: $result"
            result="$EXIT_UNKNOWN"
            ;;
    esac

    return "$result"
}
