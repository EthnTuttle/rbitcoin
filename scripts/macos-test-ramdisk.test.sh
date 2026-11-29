#!/usr/bin/env bash
# Contract: the script prints a mount only on Darwin, and the macos-test
# job points TMPDIR at that mount. Store flushes stay real.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$ROOT/scripts/macos-test-ramdisk.sh"
PASS=0
FAIL=0
source "$ROOT/scripts/contract-assert.sh"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/rbtc-ramdisk-test.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
mkdir -p "$WORK/bin"

cat >"$WORK/bin/uname" <<'EOF'
#!/bin/sh
echo Darwin
EOF
cat >"$WORK/bin/hdiutil" <<'EOF'
#!/bin/sh
echo "/dev/disk9"
EOF
cat >"$WORK/bin/diskutil" <<'EOF'
#!/bin/sh
if [ "$1" = "info" ]; then
  echo "Mount Point: /Volumes/rbtc-test"
fi
exit 0
EOF
mkdir -p "$WORK/bin-linux"
cat >"$WORK/bin-linux/uname" <<'EOF'
#!/bin/sh
echo Linux
EOF
chmod +x "$WORK/bin/uname" "$WORK/bin/hdiutil" "$WORK/bin/diskutil" "$WORK/bin-linux/uname"

# `bash` runs the script so a stripped PATH cannot hide the interpreter.
got="$(PATH="$WORK/bin:$PATH" bash "$RUN")"
assert_ok "darwin prints the ram disk mount" test "$got" = "/Volumes/rbtc-test"

# Linux uname takes the fallback and must not call hdiutil.
plain="$(PATH="$WORK/bin-linux:$PATH" bash "$RUN")"
assert_ok "a non-darwin host prints nothing" test -z "$plain"

assert_ok "ram disk is APFS so a sparse set_len stays a hole" \
  grep -q 'erasevolume APFS' "$RUN"

# Run the macos-test `ram disk` step. A grep for the script name stays
# green if that step stops writing TMPDIR.
ram_disk_step_body() {
  awk '
    /^  macos-test:/ { in_job = 1; next }
    in_job && /^  [a-z]/ { exit }
    in_job && /^      - name: ram disk$/ { in_step = 1; next }
    in_step && /^        run: \|$/ { in_body = 1; next }
    in_body && !/^          / { exit }
    in_body { sub(/^          /, ""); print }
  ' "$ROOT/.github/workflows/ci.yml"
}
# A comment that repeats the setting must not count. The line is the
# active key, with nothing after it.
macos_test_job() {
  awk '/^  macos-test:/{p=1;next} p&&/^  [a-z]/{exit} p' "$ROOT/.github/workflows/ci.yml"
}
assert_ok "macos-test caches workspace crates under a new key" bash -c '
  set -euo pipefail
  job=$1
  printf "%s\n" "$job" | grep -Eq "^[[:space:]]+cache-workspace-crates: \"true\"$"
  printf "%s\n" "$job" | grep -Eq "^[[:space:]]+prefix-key: v2-ws$"
  printf "%s\n" "$job" | grep -Eq "^[[:space:]]+run: \\./scripts/macos-test-freshen\\.sh$"
  printf "%s\n" "$job" | grep -Eq "^[[:space:]]+run: \\./scripts/macos-test-freshen\\.sh save$"
  printf "%s\n" "$job" | grep -Eq "^[[:space:]]+path: target/macos-src\\.sha$"
  printf "%s\n" "$job" | grep -Fq "macos-test-freshen.sh hash"
' _ "$(macos_test_job)"

assert_ok "a matching source stamp freshens artifacts and a change does not" bash -c '
  set -euo pipefail
  root=$1; script=$2
  mkdir -p "$root/crates/pkg" "$root/target/dev/deps"
  printf "fn x() {}\n" >"$root/crates/pkg/lib.rs"
  printf "[package]\nname = \"pkg\"\n" >"$root/crates/pkg/Cargo.toml"
  printf "[workspace]\n" >"$root/Cargo.toml"
  printf "lock\n" >"$root/Cargo.lock"
  old="$root/target/dev/deps/lib.rlib"
  ref="$root/ref"
  : >"$old"
  touch -d "@0" "$old" "$ref"
  export RBTC_FRESHEN_ROOT="$root" RBTC_FRESHEN_TARGET="$root/target/dev"
  bash "$script" save
  # rust-cache cleans target/dev before upload and does not upload on a
  # full hit. The stamp has to live outside that directory.
  test -f "$root/target/macos-src.sha"
  rm -rf "$root/target/dev"
  mkdir -p "$root/target/dev/deps"
  : >"$old"
  python3 -c "import os,sys; os.utime(sys.argv[1], (0, 0))" "$old"
  test -f "$root/target/macos-src.sha"
  python3 -c "import os,sys; os.utime(sys.argv[1], (2000000000, 2000000000))" "$root/crates/pkg/lib.rs"
  bash "$script"
  src_mtime=$(python3 -c "import os,sys; print(int(os.stat(sys.argv[1]).st_mtime))" "$root/crates/pkg/lib.rs")
  test "$src_mtime" -lt 2000000000
  # Touching cached artifacts makes a later dependency newer than the crate
  # that uses it, so cargo rebuilds the crate. The rlib stays put.
  rlib_mtime=$(python3 -c "import os,sys; print(int(os.stat(sys.argv[1]).st_mtime))" "$old")
  test "$rlib_mtime" = 0
  printf "fn x() { let _ = 1; }\n" >"$root/crates/pkg/lib.rs"
  python3 -c "import os,sys; os.utime(sys.argv[1], (2000000000, 2000000000))" "$root/crates/pkg/lib.rs"
  bash "$script"
  src_mtime=$(python3 -c "import os,sys; print(int(os.stat(sys.argv[1]).st_mtime))" "$root/crates/pkg/lib.rs")
  test "$src_mtime" = 2000000000
' _ "$WORK/fresh-src" "$ROOT/scripts/macos-test-freshen.sh"

assert_ok "macos-test ram disk step writes TMPDIR" bash -c '
  body=$1; root=$2; envfile=$3; pathbin=$4
  test -n "$body"
  : >"$envfile"
  (cd "$root" && GITHUB_ENV="$envfile" PATH="$pathbin:$PATH" bash -c "$body")
  grep -qx "TMPDIR=/Volumes/rbtc-test" "$envfile"
' _ "$(ram_disk_step_body)" "$ROOT" "$WORK/github-env" "$WORK/bin"

echo "macos-test-ramdisk: $PASS passed, $FAIL failed"
((FAIL == 0))
