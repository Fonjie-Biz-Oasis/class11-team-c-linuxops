#!/usr/bin/env bash
# Isolated regression suite for LinuxOps backup module
set -uo pipefail
MODULE=${1:-$(cd "$(dirname "$0")" && pwd)/backup-integrated-corrected.sh}
MODULE=$(realpath -- "$MODULE") || exit 1
[[ -f $MODULE ]] || exit 1
ROOT=$(mktemp -d) || exit 1
[[ -n $ROOT && $ROOT == /tmp/* ]] || { echo 'Unsafe temporary root' >&2; exit 1; }
trap 'rm -rf -- "$ROOT"' EXIT
export BACKUP_SOURCE="$ROOT/source" BACKUP_DESTINATION="$ROOT/backups" BACKUP_RESTORE_DESTINATION="$ROOT/recovery" BACKUP_RETENTION_DAYS=7
mkdir -p "$BACKUP_SOURCE" "$BACKUP_DESTINATION" "$BACKUP_RESTORE_DESTINATION"
printf 'sample\n' > "$BACKUP_SOURCE/sample.txt"
PASS=0; FAIL=0
ok(){ printf 'PASS: %s\n' "$1"; PASS=$((PASS+1)); }
bad(){ printf 'FAIL: %s\n' "$1"; FAIL=$((FAIL+1)); }
run(){ bash "$MODULE" "$@"; }
if run create >/dev/null 2>&1; then ok 'create'; else bad 'create'; fi
ARCHIVE=$(find "$BACKUP_DESTINATION" -maxdepth 1 -name 'appdata-*.tar.gz' -type f -print -quit)
if [[ -n $ARCHIVE && -f $ARCHIVE.sha256 ]]; then ok 'published pair'; else bad 'published pair'; fi
if [[ -n $ARCHIVE ]] && run verify "$ARCHIVE" >/dev/null 2>&1; then ok 'verify'; else bad 'verify'; fi
if run verify "$BACKUP_DESTINATION/appdata-20000101-000000.tar.gz" >/dev/null 2>&1; then bad 'missing archive'; else ok 'missing archive'; fi
if [[ -n $ARCHIVE ]] && run restore "$ARCHIVE" >/dev/null 2>&1; then ok 'restore'; else bad 'restore'; fi
RESTORED="$BACKUP_RESTORE_DESTINATION/$(basename "$ARCHIVE" .tar.gz)/source/sample.txt"
if cmp -s "$BACKUP_SOURCE/sample.txt" "$RESTORED"; then ok 'content comparison'; else bad 'content comparison'; fi
if run restore "$ARCHIVE" >/dev/null 2>&1; then bad 'repeat restore'; else ok 'repeat restore'; fi
if BACKUP_RESTORE_DESTINATION="$BACKUP_SOURCE" run restore "$ARCHIVE" >/dev/null 2>&1; then bad 'overlap reject'; else ok 'overlap reject'; fi
CORRUPT="$BACKUP_DESTINATION/appdata-20000102-000000.tar.gz"
cp "$ARCHIVE" "$CORRUPT"; printf '%s  %s\n' "$(sha256sum "$ARCHIVE" | cut -d ' ' -f1)" "$CORRUPT" > "$CORRUPT.sha256"
printf 'corrupt\n' >> "$CORRUPT"
if run verify "$CORRUPT" >/dev/null 2>&1; then bad 'corruption reject'; else ok 'corruption reject'; fi
UNSAFE="$BACKUP_DESTINATION/appdata-20000103-000000.tar.gz"
python3 - "$UNSAFE" <<'PY'
import tarfile,sys,io
with tarfile.open(sys.argv[1],'w:gz') as t:
 b=b'x';m=tarfile.TarInfo('../escape');m.size=1;t.addfile(m,io.BytesIO(b))
PY
sha256sum "$UNSAFE" > "$UNSAFE.sha256"
if run restore "$UNSAFE" >/dev/null 2>&1; then bad 'unsafe archive'; else ok 'unsafe archive'; fi
OLD="$BACKUP_DESTINATION/appdata-20000104-000000.tar.gz"
cp "$ARCHIVE" "$OLD"; sha256sum "$OLD" > "$OLD.sha256"
DRY=$(run cleanup --dry-run 2>&1)
if [[ $DRY == *"$OLD"* && -f $OLD ]]; then ok 'dry-run'; else bad 'dry-run'; fi
if run cleanup --apply >/dev/null 2>&1 && [[ ! -e $OLD && ! -e $OLD.sha256 ]]; then ok 'old valid pair removed'; else bad 'old valid pair removed'; fi
if [[ -f $CORRUPT && ! -e $UNSAFE ]]; then ok 'corrupt pair retained, old valid unsafe pair removed'; else bad 'corrupt pair retained, old valid unsafe pair removed'; fi
if [[ -f $ARCHIVE ]] && run verify "$ARCHIVE" >/dev/null 2>&1; then ok 'recent retained'; else bad 'recent retained'; fi
printf '\nPassed: %s\nFailed: %s\n' "$PASS" "$FAIL"
(( FAIL == 0 ))
