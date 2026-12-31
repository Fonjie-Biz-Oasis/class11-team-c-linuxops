#!/usr/bin/env bash
# shellcheck disable=SC2034  # exit codes are used by linuxops.sh and the modules that source this file
# lib/common.sh — shared helpers. This file is LOADED by other scripts, never run alone.

# ---------- Exit codes: each number has ONE meaning ----------
readonly EXIT_OK=0          # everything fine
readonly EXIT_WARN=1        # works, but needs attention
readonly EXIT_CRIT=2        # failed / emergency
readonly EXIT_UNKNOWN=3     # could not check (e.g. no permission)
readonly EXIT_USAGE=64      # the person typed the command wrong
readonly EXIT_CONFIG=78     # settings file missing or broken

# ---------- The diary pen ----------
# How to use:  log LEVEL MODULE "message"     LEVEL = INFO / OK / WARN / ERROR
log() {
  local level="$1" module="$2"
  shift 2
  local ts line
  ts="$(date '+%Y-%m-%d %H:%M:%S%z')"
  line="${ts} [${level}] [${module}] $*"

  # 1) Show it on screen (problems go to the "error" channel)
  if [[ "$level" == "ERROR" || "$level" == "WARN" ]]; then
    echo "$line" >&2
  else
    echo "$line"
  fi

  # 2) Write it in the diary file. If we can't, complain but don't crash.
  if [[ -n "${LOG_FILE:-}" ]]; then
    if ! echo "$line" >> "$LOG_FILE" 2>/dev/null; then
      echo "${ts} [WARN] [common] Cannot write to log file: $LOG_FILE" >&2
    fi
  fi
}

# Stop everything with a message and an exit code
die() {
  local code="$1" module="$2"
  shift 2
  log ERROR "$module" "$*"
  exit "$code"
}

# ---------- The settings reader ----------
# Reads KEY=value lines. It never RUNS the file, so a bad file can't run commands.
load_config() {
  local file="${LINUXOPS_CONFIG:-/etc/linuxops/linuxops.conf}"
  [[ -r "$file" ]] || die "$EXIT_CONFIG" common "Config file not readable: $file"

  local key value
  while IFS='=' read -r key value || [[ -n "$key" ]]; do
    [[ -z "$key" || "$key" == \#* ]] && continue          # skip empty lines and comments
    [[ "$key" =~ ^[A-Z_][A-Z0-9_]*$ ]] \
      || die "$EXIT_CONFIG" common "Bad config key '$key' in $file"
    printf -v "$key" '%s' "$value"                        # make a variable called $key
  done < "$file"

  require_config LOG_FILE
}

# Make sure settings exist.  Example:  require_config DISK_WARN DISK_CRIT
require_config() {
  local k
  for k in "$@"; do
    [[ -n "${!k:-}" ]] || die "$EXIT_CONFIG" common "Missing required config value: $k"
  done
}

# Make sure settings are whole numbers.  Example:  require_int DISK_WARN
require_int() {
  local k
  for k in "$@"; do
    [[ "${!k}" =~ ^[0-9]+$ ]] || die "$EXIT_CONFIG" common "$k must be a number, got '${!k}'"
  done
}

# ---------- The "are you sure?" button ----------
# Returns 0 for yes, 1 for no. Skipped when --yes was given.
confirm() {
  local prompt="$1" answer
  [[ "${ASSUME_YES:-0}" == "1" ]] && return 0
  if [[ ! -t 0 ]]; then                    # nobody at the keyboard (e.g. cron)
    log ERROR common "Confirmation needed but no terminal. Re-run with --yes if intended."
    return 1
  fi
  read -r -p "$prompt [y/N]: " answer
  [[ "$answer" == "y" || "$answer" == "Y" ]]
}

# Run ONE command as the boss (root) only when needed
run_priv() {
  if [[ "$EUID" -eq 0 ]]; then "$@"; else sudo "$@"; fi
}
