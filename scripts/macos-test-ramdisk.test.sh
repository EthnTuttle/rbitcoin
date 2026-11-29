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
assert_ok "macos-test job sets TMPDIR from the ram disk" \
  bash -c 'awk "/^  macos-test:/{p=1;next} p&&/^  [a-z]/{exit} p" "$1" | grep -q macos-test-ramdisk.sh' _ "$ROOT/.github/workflows/ci.yml"

echo "macos-test-ramdisk: $PASS passed, $FAIL failed"
((FAIL == 0))
