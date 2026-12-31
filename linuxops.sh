#!/usr/bin/env bash
# linuxops.sh — the single front door for the LinuxOps toolkit
set -euo pipefail

# Find our own folder (works even through the shortcut /usr/local/bin/linuxops)
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

VERSION="1.0.0"

usage() {
  cat <<'EOF'
LinuxOps — Linux operations toolkit

Usage: linuxops [--yes] <command> [arguments]

Commands:
  health                       Check CPU, memory and disk against limits
  users create <name> [group]  Create an approved lab user
  users lock <name>            Lock a departing user's account
  backup [create|verify <archive>|list|cleanup]
  restore <archive>            Restore an archive into the approved restore folder
  services status              Show status of approved services
  services restart <name>      Restart an approved service (asks first)
  logs rotate                  Archive and rotate the toolkit log
  security                     Audit admin accounts and risky permissions
  report                       One report with everything
  --help                       Show this help
  --version                    Show version

Options:
  --yes, -y   Don't ask "are you sure?" (for automation)

Exit codes: 0=OK 1=WARNING 2=CRITICAL/FAILED 3=UNKNOWN 64=USAGE 78=CONFIG
Settings:   $LINUXOPS_CONFIG or /etc/linuxops/linuxops.conf
EOF
}

main() {
  # 1. Pull out --yes from anywhere in the command
  ASSUME_YES=0
  local args=() a
  for a in "$@"; do
    case "$a" in
      --yes|-y) ASSUME_YES=1 ;;
      *)        args+=("$a") ;;
    esac
  done
  set -- "${args[@]}"

  # 2. No command at all? Show help and fail.
  if [[ $# -lt 1 ]]; then
    usage >&2
    exit "$EXIT_USAGE"
  fi

  # 3. Is the command real? Check BEFORE touching anything.
  local cmd="$1"
  shift
  case "$cmd" in
    -h|--help|help) usage; exit "$EXIT_OK" ;;
    --version)      echo "linuxops $VERSION"; exit "$EXIT_OK" ;;
    health|users|backup|restore|services|logs|security|report) ;;
    *) echo "Unknown command: '$cmd'" >&2; usage >&2; exit "$EXIT_USAGE" ;;
  esac

  # 4. Read the settings card
  load_config

  # 5. Send the command to the right module, and keep its exit code
  local rc=0
  # shellcheck disable=SC1091  # modules are added in their own PRs and loaded at run time
  case "$cmd" in
    health)   source "$SCRIPT_DIR/modules/monitoring.sh"; monitoring_main "$@" || rc=$? ;;
    users)    source "$SCRIPT_DIR/modules/users.sh";      users_main "$@"      || rc=$? ;;
    backup)   source "$SCRIPT_DIR/modules/backup.sh";     backup_main "$@"     || rc=$? ;;
    restore)  source "$SCRIPT_DIR/modules/backup.sh";     backup_restore "$@"  || rc=$? ;;
    services) source "$SCRIPT_DIR/modules/services.sh";   services_main "$@"   || rc=$? ;;
    logs)     source "$SCRIPT_DIR/modules/logs.sh";       logs_main "$@"       || rc=$? ;;
    security) source "$SCRIPT_DIR/modules/security.sh";   security_main "$@"   || rc=$? ;;
    report)   source "$SCRIPT_DIR/modules/logs.sh";       report_main "$@"     || rc=$? ;;
  esac
  exit "$rc"
}

main "$@"
