#!/usr/bin/env bash
# Regenerate patches/linux-x64.patch from the working tree, including new files, and prove it is consistent.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
UPSTREAM="$ROOT/.build/upstream"
PATCH="$ROOT/patches/linux-x64.patch"

[[ -d $UPSTREAM ]] || { echo "no upstream checkout at $UPSTREAM" >&2; exit 1; }

# Intent-to-add makes new files part of the diff; without it a new module silently never reaches CI.
git -C "$UPSTREAM" add -N .
git -C "$UPSTREAM" -c diff.mnemonicPrefix=false diff > "$PATCH.tmp"
trap 'rm -f "$PATCH.tmp"' EXIT

# The shared preflight owns the guard list and reverse-applies the result to the checkout, which
# proves the tree and the patch describe the same change.
if ! "$ROOT/scripts/check-patch.sh" "$PATCH.tmp" >/dev/null; then
  echo "patch: preflight rejected the regenerated patch" >&2
  exit 1
fi

mv "$PATCH.tmp" "$PATCH"
echo "patch: $(grep -c '^diff --git' "$PATCH") files, $(wc -l < "$PATCH") lines"
echo "check: consistent with the checkout"
