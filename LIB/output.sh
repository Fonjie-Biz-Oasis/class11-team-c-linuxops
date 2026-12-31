#!/usr/bin/env bash

# LinuxOps - Shared Output Library
# FR-022 - Common readable output format

output_message() {
    local level="$1"
    local message="$2"

    printf '[%s] %-7s %s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" \
        "$level" \
        "$message"
}
