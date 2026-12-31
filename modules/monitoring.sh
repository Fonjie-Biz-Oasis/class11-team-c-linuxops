#!/usr/bin/env bash

# LinuxOps Toolkit - Monitoring Module
# Author: Abdoul
# Ticket: #6
# Description: Monitor CPU, memory, disk and hostname.

load_monitoring_config() {
    local config_file="${LINUXOPS_CONFIG:-}"
    local key value

    if [[ -z "$config_file" || ! -r "$config_file" ]]; then
        echo "ERROR: Configuration file missing or unreadable" >&2
        return 78
    fi

    while IFS='=' read -r key value || [[ -n "$key" ]]; do
        case "$key" in
            CPU_WARNING|CPU_CRITICAL|\
            MEMORY_WARNING|MEMORY_CRITICAL|\
            DISK_WARNING|DISK_CRITICAL)
                printf -v "$key" '%s' "$value"
                ;;
        esac
    done < "$config_file"
}

validate_thresholds() {
    local resource="$1"
    local warning="$2"
    local critical="$3"

    if [[ ! "$warning" =~ ^(0|[1-9][0-9]{0,2})$ ||
          ! "$critical" =~ ^(0|[1-9][0-9]{0,2})$ ]]; then
        echo "ERROR: Invalid or missing $resource thresholds" >&2
        return 78
    fi

    if (( warning > 100 || critical > 100 ||
          warning >= critical )); then
        echo "ERROR: Invalid $resource threshold range" >&2
        return 78
    fi
}

classify_health() {
    local usage="$1"
    local warning="$2"
    local critical="$3"

    awk -v usage="$usage" \
        -v warning="$warning" \
        -v critical="$critical" '
        BEGIN {
            if (usage >= critical)
                print "CRITICAL"
            else if (usage >= warning)
                print "WARNING"
            else
                print "OK"
        }
    '
}

get_cpu_usage() {
    mpstat 1 3 | awk '
        /^Average:/ && $2 == "all" {
            printf "%.2f", 100 - $NF
            found = 1
        }
        END {
            if (!found) exit 1
        }
    '
}

get_memory_usage() {
    free -m | awk '
        /^Mem:/ && $2 > 0 {
            printf "%.2f", ($3 / $2) * 100
            found = 1
        }
        END {
            if (!found) exit 1
        }
    '
}

get_disk_usage() {
    local usage

    usage=$(LC_ALL=C df -P /) || return 1

    printf '%s\n' "$usage" | awk '
        NR == 2 && $5 ~ /^[0-9]+%$/ {
            gsub(/%/, "", $5)
            print $5
            found = 1
        }
        END {
            if (!found) exit 1
        }
    '
}

recommend_action() {
    local resource="$1"
    local status="$2"

    case "$resource:$status" in
        CPU:WARNING)
            echo "CPU: Check running processes using top."
            ;;
        CPU:CRITICAL)
            echo "CPU: Investigate high CPU usage immediately."
            ;;
        Memory:WARNING)
            echo "Memory: Check memory-intensive processes."
            ;;
        Memory:CRITICAL)
            echo "Memory: Investigate memory pressure immediately."
            ;;
        Disk:WARNING)
            echo "Disk: Review unnecessary files and logs."
            ;;
        Disk:CRITICAL)
            echo "Disk: Free disk space immediately and safely."
            ;;
        *:OK)
            echo "$resource: No action required."
            ;;
    esac
}

main() {
    set -euo pipefail
    export LC_ALL=C

    load_monitoring_config || exit 78

    validate_thresholds CPU \
        "${CPU_WARNING:-}" "${CPU_CRITICAL:-}" || exit 78

    validate_thresholds MEMORY \
        "${MEMORY_WARNING:-}" "${MEMORY_CRITICAL:-}" || exit 78

    validate_thresholds DISK \
        "${DISK_WARNING:-}" "${DISK_CRITICAL:-}" || exit 78

    echo "================================="
    echo "     LinuxOps Health Monitor"
    echo "================================="

    echo "Hostname: $(hostname)"
    echo "Date: $(date)"

    if cpu_usage=$(get_cpu_usage); then
        echo "CPU Usage: ${cpu_usage}%"
    else
        echo "ERROR: Unable to collect CPU usage" >&2
        exit 1
    fi

    if memory_usage=$(get_memory_usage); then
        echo "Memory Usage: ${memory_usage}%"
    else
        echo "ERROR: Unable to collect memory usage" >&2
        exit 1
    fi

    if disk_usage=$(get_disk_usage); then
        echo "Disk Usage: ${disk_usage}%"
    else
        echo "ERROR: Unable to collect disk usage" >&2
        exit 1
    fi
    # Classify actual resource usage
    cpu_status=$(classify_health \
        "$cpu_usage" "$CPU_WARNING" "$CPU_CRITICAL")

    memory_status=$(classify_health \
        "$memory_usage" "$MEMORY_WARNING" "$MEMORY_CRITICAL")

    disk_status=$(classify_health \
        "$disk_usage" "$DISK_WARNING" "$DISK_CRITICAL")

    # Display resource health status
    echo "--------------------------------"
    echo "Resource Health Status"
    echo "--------------------------------"
    echo "CPU Status: $cpu_status"
    echo "Memory Status: $memory_status"
    echo "Disk Status: $disk_status"

    echo "--------------------------------"
    echo "Recommended Actions"
    echo "--------------------------------"

    recommend_action "CPU" "$cpu_status"
    recommend_action "Memory" "$memory_status"
    recommend_action "Disk" "$disk_status"

}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
