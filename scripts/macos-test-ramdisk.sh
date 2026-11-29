#!/usr/bin/env bash
# Print a ram-disk mount for TMPDIR, or nothing when this host is not
# Darwin. Store tests flush for real; on macOS that flush is F_FULLFSYNC
# and a ram disk returns without waiting on the machine's disk. Linux CI
# uses tmpfs for the same reason. The required `macos` smoke job stays
# on disk.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  exit 0
fi

# 512-byte sectors. 3 GiB is enough for the suite and less than the
# runner's RAM.
sectors="${RBTC_TEST_RAMDISK_SECTORS:-6291456}"
dev="$(hdiutil attach -nomount "ram://${sectors}" | awk 'NF { print $1; exit }')"
test -n "$dev"
diskutil erasevolume HFS+ rbtc-test "$dev" >/dev/null
mount="$(diskutil info "$dev" | awk -F': +' '/Mount Point/ { print $2; exit }')"
test -n "$mount"
printf '%s\n' "$mount"
