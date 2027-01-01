#!/usr/bin/env bash
# LinuxOps backup and recovery | FR-013 through FR-016
# Sourceable by linuxops.sh; executable standalone for regression testing.
backup_error() { printf 'ERROR: %s\n' "$*" >&2; return 1; }
backup_usage() { printf 'Usage: backup [create|verify ARCHIVE|list|cleanup [--dry-run|--apply]]; restore ARCHIVE\n'; }
backup_canonical() { (cd -P -- "$1" && pwd -P); }
backup_dir_check() { [[ ${1:-} == /* && $1 != / && -d $1 && ! -L $1 ]] || { backup_error "$2 must be an existing absolute non-symlink directory other than /."; return 1; }; }
backup_dir() { backup_dir_check "${BACKUP_DEST:-}" BACKUP_DEST; }
backup_within() { [[ $1 == "$2" || $1 == "$2/"* ]]; }
backup_archive_check() {
  local a=${1:-} b
  backup_dir || return 1
  [[ $a == /* && -f $a && ! -L $a ]] || { backup_error 'Archive missing or not a regular file.'; return 1; }
  b=${a##*/}
  [[ $b =~ ^appdata-[0-9]{8}-[0-9]{6}\.tar\.gz$ ]] || { backup_error 'Unrecognized archive name.'; return 1; }
  [[ $(backup_canonical "$(dirname -- "$a")") == "$(backup_canonical "$BACKUP_DEST")" ]] || { backup_error 'Archive outside backup directory.'; return 1; }
  [[ -f $a.sha256 && ! -L $a.sha256 ]] || { backup_error 'Checksum missing or invalid.'; return 1; }
}
backup_verify_quiet() {
  local a=${1:-} line='' digest actual
  backup_archive_check "$a" || return 1
  IFS= read -r line < "$a.sha256" || [[ -n $line ]]
  [[ $line =~ ^([[:xdigit:]]{64})\ \ (.+)$ ]] || { backup_error 'Invalid checksum record.'; return 1; }
  digest=${BASH_REMATCH[1],,}
  [[ ${BASH_REMATCH[2]} == "$a" ]] || { backup_error 'Checksum references another archive.'; return 1; }
  actual=$(sha256sum -- "$a") || return 1
  [[ ${actual:0:64} == "$digest" ]] || { backup_error 'Archive checksum mismatch.'; return 1; }
}
backup_verify() { backup_verify_quiet "$1" && printf 'SUCCESS: SHA-256 verified: %s\n' "$1"; }
backup_create() {
  local src dst stamp archive checksum ta='' tc='' published=0 checked=0 status=0
  backup_dir_check "${BACKUP_SOURCE:-}" BACKUP_SOURCE || return 1
  backup_dir || return 1
  src=$(backup_canonical "$BACKUP_SOURCE") || return 1
  dst=$(backup_canonical "$BACKUP_DEST") || return 1
  if backup_within "$dst" "$src" || backup_within "$src" "$dst"; then backup_error 'Source and backup directory overlap.'; return 1; fi
  stamp=$(date +%Y%m%d-%H%M%S) || return 1
  archive="$dst/appdata-$stamp.tar.gz"; checksum="$archive.sha256"
  [[ ! -e $archive && ! -L $archive && ! -e $checksum && ! -L $checksum ]] || { backup_error 'Backup filename collision.'; return 1; }
  ta=$(mktemp "$dst/.appdata-temp-XXXXXXXX") || return 1
  tc=$(mktemp "$dst/.appdata-sha256-temp-XXXXXXXX") || { rm -- "$ta"; return 1; }
  if tar -czf - -C "$(dirname -- "$src")" "$(basename -- "$src")" > "$ta" && ln -- "$ta" "$archive"; then
    published=1
    if sha256sum -- "$archive" > "$tc" && sha256sum -c -- "$tc" && ln -- "$tc" "$checksum"; then checked=1; fi
  fi
  (( published && checked )) || status=1
  rm -- "$ta" "$tc" || status=1
  if (( published && !checked )); then printf 'WARNING: Incomplete archive remains: %s\n' "$archive" >&2; fi
  (( status == 0 )) || { backup_error 'Backup creation/publication failed.'; return 1; }
  printf 'SUCCESS: Backup created: %s\nChecksum: %s\n' "$archive" "$checksum"
}
backup_validate_archive() {
python3 - "$1" <<'PY'
import sys, tarfile
try:
 with tarfile.open(sys.argv[1], 'r:gz') as t:
  members=t.getmembers()
  if not members: raise ValueError('empty archive')
  kinds={}
  for m in members:
   n=m.name.rstrip('/')
   parts=n.split('/')
   if (not n or n.startswith('/') or any(x in ('','.','..') for x in parts)
       or '\\' in n or any(ord(c)<32 or ord(c)==127 for c in n)
       or not (m.isfile() or m.isdir()) or n in kinds):
    raise ValueError('unsafe name, type, or duplicate')
   kinds[n]='dir' if m.isdir() else 'file'
  for n in kinds:
   parts=n.split('/')
   for i in range(1,len(parts)):
    if kinds.get('/'.join(parts[:i]))=='file': raise ValueError('file used as parent')
except (OSError,tarfile.TarError,ValueError) as e:
 print('ERROR: Unsafe archive:',e,file=sys.stderr);sys.exit(1)
PY
}
backup_restore() {
  local a=${1:-} src dst root target name
  backup_verify_quiet "$a" || return 1
  backup_dir_check "${BACKUP_SOURCE:-}" BACKUP_SOURCE || return 1
  backup_dir_check "${RESTORE_DEST:-}" RESTORE_DEST || return 1
  src=$(backup_canonical "$BACKUP_SOURCE") || return 1
  dst=$(backup_canonical "$BACKUP_DEST") || return 1
  root=$(backup_canonical "$RESTORE_DEST") || return 1
  if backup_within "$root" "$src" || backup_within "$src" "$root" || backup_within "$root" "$dst" || backup_within "$dst" "$root"; then
    backup_error 'Recovery destination overlaps source or backup storage.'; return 1
  fi
  backup_validate_archive "$a" || return 1
  name=${a##*/}; target="$root/${name%.tar.gz}"
  [[ ! -e $target && ! -L $target ]] || { backup_error 'Recovery target already exists.'; return 1; }
  (umask 077; mkdir -- "$target") || return 1
  if ! tar -xzf "$a" -C "$target" --no-same-owner --no-same-permissions --keep-old-files; then
    backup_error "Extraction failed; inspect partial recovery at $target"; return 1
  fi
  if ! python3 - "$a" "$target" <<'PY'
import os,sys,tarfile,hashlib,stat
archive,root=sys.argv[1:]
try:
 with tarfile.open(archive,'r:gz') as tf:
  for m in tf:
   p=os.path.join(root,m.name)
   s=os.lstat(p)
   if m.isdir():
    if not stat.S_ISDIR(s.st_mode): raise ValueError('directory mismatch')
   else:
    if not stat.S_ISREG(s.st_mode) or s.st_size!=m.size: raise ValueError('file mismatch')
    h1=hashlib.sha256();h2=hashlib.sha256()
    with tf.extractfile(m) as f:
     for b in iter(lambda:f.read(65536),b''): h1.update(b)
    with open(p,'rb') as f:
     for b in iter(lambda:f.read(65536),b''): h2.update(b)
    if h1.digest()!=h2.digest(): raise ValueError('content mismatch')
except (OSError,tarfile.TarError,ValueError) as e:
 print('ERROR: Restored content verification failed:',e,file=sys.stderr);sys.exit(1)
PY
  then backup_error "Restored content verification failed; inspect $target"; return 1; fi
  printf 'SUCCESS: Restored to %s\n' "$target"
}
backup_list() { backup_dir || return 1; find "$BACKUP_DEST" -maxdepth 1 -type f -name 'appdata-????????-??????.tar.gz' -print | LC_ALL=C sort; }
backup_cleanup() {
  local mode=${1:---dry-run} days root file base stamp epoch cutoff sum
  [[ $mode == --dry-run || $mode == --apply ]] || { backup_error 'Use --dry-run or --apply.'; return 2; }
  backup_dir || return 1
  days=${BACKUP_RETENTION_DAYS:-}
  [[ $days =~ ^[0-9]{1,4}$ && $days -ge 1 ]] || { backup_error 'Retention days must be 1-9999.'; return 1; }
  root=$(backup_canonical "$BACKUP_DEST") || return 1
  cutoff=$(date -d "$days days ago" +%s) || return 1
  while IFS= read -r -d '' file; do
    base=${file##*/}
    [[ $base =~ ^appdata-([0-9]{8})-([0-9]{6})\.tar\.gz$ ]] || continue
    stamp="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"
    epoch=$(date -d "${stamp:0:4}-${stamp:4:2}-${stamp:6:2} ${stamp:8:2}:${stamp:10:2}:${stamp:12:2}" +%s 2>/dev/null) || continue
    (( epoch < cutoff )) || continue
    sum="$file.sha256"
    [[ -f $sum && ! -L $sum && -f $file && ! -L $file ]] || { printf 'SKIP incomplete pair: %s\n' "$file" >&2; continue; }
    [[ $(backup_canonical "$(dirname -- "$file")") == "$root" ]] || continue
    if ! backup_verify_quiet "$file" >/dev/null 2>&1; then printf 'SKIP invalid/corrupt pair: %s\n' "$file" >&2; continue; fi
    if [[ $mode == --dry-run ]]; then printf 'WOULD DELETE: %s and %s\n' "$file" "$sum"
    else
      rm -- "$file" "$sum" || { backup_error 'Retention deletion failed.'; return 1; }
      printf 'DELETED: %s and %s\n' "$file" "$sum"
    fi
  done < <(find "$root" -maxdepth 1 -type f -name 'appdata-*.tar.gz' -print0)
}
backup_main() {
  local cmd=${1:-create}
  if (( $# )); then shift; fi
  case "$cmd" in
    create) [[ $# -eq 0 ]] || { backup_usage >&2; return 64; }; backup_create ;;
    verify) [[ $# -eq 1 ]] || { backup_usage >&2; return 64; }; backup_verify "$1" ;;
    list) [[ $# -eq 0 ]] || { backup_usage >&2; return 64; }; backup_list ;;
    cleanup) [[ $# -le 1 ]] || { backup_usage >&2; return 64; }; backup_cleanup "${1:---dry-run}" ;;
    *) backup_usage >&2; return 64 ;;
  esac
}
# Called by linuxops.sh as: backup_restore ARCHIVE
# Note: the shared CLI validates the number of arguments before sourcing.
backup_standalone() {
  local cmd=${1:-create}
  if [[ $cmd == restore ]]; then
    [[ $# -eq 2 ]] || { backup_usage >&2; return 64; }
    backup_restore "$2"
  elif [[ $cmd == help || $cmd == --help || $cmd == -h ]]; then
    backup_usage
  else
    backup_main "$@"
  fi
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  backup_standalone "$@"
fi
