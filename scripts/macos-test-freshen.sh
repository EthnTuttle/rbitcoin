#!/usr/bin/env bash
# macos-test restores workspace crates from a cache. Checkout stamps
# sources at now, which is newer than the cached dep-info, so cargo
# rebuilds them. When the source hash matches the stamp saved with the
# cache, rewind those sources so they are older than the dep-info. A
# different hash leaves the checkout times in place and cargo rebuilds.
#
# Do not touch the cached tree. Touching it in directory order makes a
# dependency newer than the crate that uses it, and cargo rebuilds that
# crate.
#
# The stamp is target/macos-src.sha, outside target/dev. The pinned
# rust-cache post step cleans target/dev before upload, and a full hit
# does not upload again, so a stamp inside that tree never comes back.
# A separate actions cache stores this one file under the source hash.
set -euo pipefail

root="${RBTC_FRESHEN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
target="${RBTC_FRESHEN_TARGET:-$root/target/dev}"
stamp="${RBTC_FRESHEN_STAMP:-$root/target/macos-src.sha}"
# Older than any dep-info written by a real cargo build.
rewind_mtime=1

source_hash() {
  local src="" list
  list="$(mktemp)"
  if [[ -d "$root/crates" ]]; then
    find "$root/crates" -type f \( -name '*.rs' -o -name 'Cargo.toml' \) -print0 >"$list"
  fi
  if [[ -s "$list" ]]; then
    src="$(sort -z "$list" | xargs -0 sha256sum | sha256sum | awk '{ print $1 }')"
  fi
  rm -f "$list"
  { printf '%s\n' "$src"; sha256sum "$root/Cargo.toml" "$root/Cargo.lock"; } |
    sha256sum |
    awk '{ print $1 }'
}

rewind_sources() {
  python3 - "$root" "$rewind_mtime" <<'PY'
import os
import sys

root = sys.argv[1]
when = int(sys.argv[2])
files = []
crates = os.path.join(root, "crates")
if os.path.isdir(crates):
    for dirpath, _dirs, names in os.walk(crates):
        for name in names:
            if name.endswith(".rs") or name == "Cargo.toml":
                files.append(os.path.join(dirpath, name))
for name in ("Cargo.toml", "Cargo.lock"):
    path = os.path.join(root, name)
    if os.path.isfile(path):
        files.append(path)
for path in files:
    os.utime(path, (when, when))
PY
}

if [[ "${1:-}" == hash ]]; then
  source_hash
  exit 0
fi

if [[ "${1:-}" == save ]]; then
  mkdir -p "$(dirname "$stamp")"
  source_hash >"$stamp"
  exit 0
fi

if [[ ! -f "$stamp" ]]; then
  echo "freshen: no-stamp"
  exit 0
fi
if [[ "$(source_hash)" == "$(cat "$stamp")" ]]; then
  echo "freshen: rewind"
  rewind_sources
else
  echo "freshen: stale"
fi
