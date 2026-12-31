#!/usr/bin/env bash
# shellcheck disable=SC2034  # exit codes are used by linuxops.sh and the modules that source this file
# lib/common.sh — shared helpers. This file is LOADED by other scripts, never run alone.

# ---------- Exit codes: each number has ONE meaning ----------
readonly EXIT_OK=0          # OK       everything fine
readonly EXIT_WARN=1        # WARN     works, but needs attention
readonly EXIT_CRIT=2        # CRIT     failed / emergency
readonly EXIT_UNKNOWN=3     # UNKNOWN  could not check (e.g. no permission)
readonly EXIT_USAGE=64      # USAGE    the person typed the command wrong
readonly EXIT_CONFIG=78     # CONFIG   settings file missing or broken

# ---------- Status labels (FR-022): use ONLY these, everywhere ----------
# Diary levels (log):     INFO  OK  WARN  ERROR
# Check results (output): [OK]  [WARN]  [CRIT]  [UNKNOWN]   (match the exit codes above)

# ---------- Settings the config file is allowed to set ----------
# Anything else is refused with exit 78, so a config file can never overwrite
# the exit codes, ASSUME_YES or other internal variables.
# Module owners: when you need a new setting, add it HERE and in config/linuxops.conf.example.
readonly CONFIG_KEYS="LOG_FILE LOG_ARCHIVE_DIR LOG_MAX_BYTES LOG_KEEP REPORT_DIR \
CPU_WARN CPU_CRIT MEM_WARN MEM_CRIT DISK_WARN DISK_CRIT DISK_PATH \
USER_PREFIX DEFAULT_USER_GROUP \
BACKUP_SOURCE BACKUP_DEST RESTORE_DEST BACKUP_RETENTION_DAYS \
ALLOWED_SERVICES AUDIT_DIRS"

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

  # 2) Write it in the diary file. If we can't, complain ONCE but don't crash.
  #    The { } 2>/dev/null hides Bash's own error, so only our warning shows.
  if [[ -n "${LOG_FILE:-}" ]]; then
    if ! { echo "$line" >> "$LOG_FILE"; } 2>/dev/null; then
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
  [[ -f "$file" && -r "$file" ]] \
    || die "$EXIT_CONFIG" common "Config file not readable (must be a readable file): $file"

  local line key value n=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    n=$((n + 1))
    [[ -z "${line//[[:space:]]/}" || "$line" =~ ^[[:space:]]*# ]] && continue   # empty or comment
    [[ "$line" == *=* ]] \
      || die "$EXIT_CONFIG" common "Bad config line $n in $file (expected KEY=value): $line"
    key="${line%%=*}"
    value="${line#*=}"
    [[ "$key" =~ ^[A-Z_][A-Z0-9_]*$ ]] \
      || die "$EXIT_CONFIG" common "Bad config key '$key' on line $n in $file"
    [[ " $CONFIG_KEYS " == *" $key "* ]] \
      || die "$EXIT_CONFIG" common "Unknown or reserved config key '$key' on line $n in $file"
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
# A missing setting is also refused with exit 78 (no need to call require_config first).
require_int() {
  local k
  for k in "$@"; do
    [[ "${!k:-}" =~ ^[0-9]+$ ]] \
      || die "$EXIT_CONFIG" common "$k must be a whole number, got '${!k:-}'"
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
