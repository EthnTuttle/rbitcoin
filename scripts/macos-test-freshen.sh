#!/usr/bin/env bash
# macos-test restores workspace crates from a cache. Checkout stamps
# sources at now, which is newer than those artifacts, so cargo would
# rebuild them. When the source hash matches the stamp saved with the
# cache, touch the tree so cargo keeps it. A different hash leaves the
# old times in place and cargo rebuilds.
#
# The stamp is target/dev/CACHEDIR.TAG. The pinned rust-cache post step
# deletes every other file in that directory before upload, and a full
# cache hit does not upload again. The tag is the one root file it keeps.
set -euo pipefail

root="${RBTC_FRESHEN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
target="${RBTC_FRESHEN_TARGET:-$root/target/dev}"
stamp="$target/CACHEDIR.TAG"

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

if [[ "${1:-}" == save ]]; then
  mkdir -p "$target"
  source_hash >"$stamp"
  exit 0
fi

if [[ ! -d "$target" || ! -f "$stamp" ]]; then
  exit 0
fi
if [[ "$(source_hash)" == "$(cat "$stamp")" ]]; then
  find "$target" -exec touch {} +
fi
