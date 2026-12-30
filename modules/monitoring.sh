#!/usr/bin/env bash

# LinuxOps Toolkit - Monitoring Module
# Author: Abdoul
# Ticket: #6
# Description: Monitor CPU, memory, disk and hostname.

set -euo pipefail

export LC_ALL=C

echo "================================="
echo "     LinuxOps Health Monitor"
echo "================================="

echo "Hostname: $(hostname)"
echo "Date: $(date)"
# CPU monitoring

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

if cpu_usage=$(get_cpu_usage); then
    echo "CPU Usage: ${cpu_usage}%"
else
    echo "ERROR: Unable to collect CPU usage" >&2
    exit 1
fi
# Memory monitoring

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

if memory_usage=$(get_memory_usage); then
    echo "Memory Usage: ${memory_usage}%"
else
    echo "ERROR: Unable to collect memory usage" >&2
    exit 1
fi
# Disk monitoring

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

if disk_usage=$(get_disk_usage); then
    echo "Disk Usage: ${disk_usage}%"
else
    echo "ERROR: Unable to collect disk usage" >&2
    exit 1
fi