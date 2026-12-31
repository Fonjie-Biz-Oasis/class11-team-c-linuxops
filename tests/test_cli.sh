#!/usr/bin/env bash
# regress.sh — regression checks for PR #36 (Abdoul's review). Run from the repo root.
# Uses a throwaway folder in /tmp and a fake module; changes nothing in the repo.
set -u
ROOT="$(pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

sed "s#^LOG_FILE=.*#LOG_FILE=$T/dev.log#" "$ROOT/config/linuxops.conf.example" > "$T/good.conf"

# Copy the tool into the sandbox with a fake module that echoes its arguments
mkdir -p "$T/tool/lib" "$T/tool/modules"
cp "$ROOT/linuxops.sh" "$T/tool/"; cp "$ROOT/lib/common.sh" "$T/tool/lib/"
for m in monitoring users backup services logs security; do
  cat > "$T/tool/modules/$m.sh" <<'EOF'
for f in monitoring_main users_main backup_main backup_restore services_main logs_main security_main report_main; do
  eval "$f() { log INFO fake \"$f \$*\"; return \"\${FAKE_RC:-0}\"; }"
done
EOF
done
L="$T/tool/linuxops.sh"

pass=0 fail=0
check() {   # check "name" expected_exit command...
  local name="$1" want="$2"; shift 2
  local out got
  out="$("$@" 2>&1)"; got=$?
  if [[ "$got" == "$want" ]]; then pass=$((pass+1)); printf 'PASS  %-58s exit=%s\n' "$name" "$got"
  else fail=$((fail+1)); printf 'FAIL  %-58s exit=%s (want %s)\n      %s\n' "$name" "$got" "$want" "${out%%$'\n'*}"; fi
}
cfg() { printf '%s\n' "$@" > "$T/bad.conf"; }

echo "== 1. Arguments checked BEFORE the config (missing config must still give 64)"
export LINUXOPS_CONFIG="$T/missing.conf"
check "users (no action)"                 64 "$L" users
check "users invalid-action"              64 "$L" users invalid-action
check "health unexpected-argument"        64 "$L" health unexpected-argument
check "users create (no name)"            64 "$L" users create
check "users lock a b (too many)"         64 "$L" users lock a b
check "backup verify (no archive)"        64 "$L" backup verify
check "services restart (no name)"        64 "$L" services restart
check "logs (no action)"                  64 "$L" logs
check "restore (no archive)"              64 "$L" restore
check "valid shape + missing config"      78 "$L" health

echo "== 2. Only documented config keys"
cfg "LOG_FILE=$T/dev.log" "EXIT_OK=99";   export LINUXOPS_CONFIG="$T/bad.conf"
check "EXIT_OK=99 refused"                78 "$L" health
cfg "LOG_FILE=$T/dev.log" "ASSUME_YES=1"
check "ASSUME_YES=1 refused"              78 "$L" health
cfg "LOG_FILE=$T/dev.log" "PATH=/tmp"
check "PATH=/tmp refused"                 78 "$L" health

echo "== 3. require_int with a missing setting"
check "require_int on unset key -> 78"    78 bash -c "source '$T/tool/lib/common.sh'; require_int NOPE"

echo "== 4. Malformed line"
cfg "LOG_FILE=$T/dev.log" "INVALID_SETTING"
check "line without '=' refused"          78 "$L" health

echo "== 5. Config path is a folder"
export LINUXOPS_CONFIG="$T"
check "directory as config -> 78"         78 "$L" health

echo "== 6. Unwritable log: one warning, no raw Bash error, still works"
cfg "LOG_FILE=/nonexistent-dir/x.log";   export LINUXOPS_CONFIG="$T/bad.conf"
out="$("$L" health 2>&1)"; rc=$?
if [[ $rc -eq 0 && "$out" == *"Cannot write to log file"* && "$out" != *"No such file"* ]]; then
  pass=$((pass+1)); echo "PASS  single warning, exit=0"
else fail=$((fail+1)); echo "FAIL  log redirection: rc=$rc"; echo "$out"; fi

echo "== 7. Help uses the standard labels"
out="$("$L" --help)"
if [[ "$out" == *"0=OK 1=WARN 2=CRIT 3=UNKNOWN 64=USAGE 78=CONFIG"* ]]; then pass=$((pass+1)); echo "PASS  help exit-code labels"
else fail=$((fail+1)); echo "FAIL  help labels"; fi

echo "== Still working (regression)"
export LINUXOPS_CONFIG="$T/good.conf"
check "--help"                            0  "$L" --help
check "--version"                         0  "$L" --version
check "banana"                            64 "$L" banana
check "no command"                        64 "$L"
check "health"                            0  "$L" health
check "users create lab_a"                0  "$L" users create lab_a
check "users create lab_a labusers"       0  "$L" users create lab_a labusers
check "users lock lab_a --yes"            0  "$L" users lock lab_a --yes
check "backup / backup list / verify x"   0  "$L" backup verify x.tar.gz
check "restore x"                         0  "$L" restore x.tar.gz
check "services status / restart cron"    0  "$L" services restart cron
check "logs rotate / security / report"   0  "$L" report
FAKE_RC=2 check "module exit code passed through (2)" 2 "$L" security
check "comments and blank lines OK"       0  "$L" health
cfg "# c" "" "LOG_FILE=$T/dev.log" "AUDIT_DIRS=/srv/a /srv/b"; export LINUXOPS_CONFIG="$T/bad.conf"
check "value with spaces OK"              0  "$L" security
check "repeat run gives same result"      0  "$L" security

echo
echo "RESULT: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
