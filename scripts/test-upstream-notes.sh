#!/usr/bin/env bash
# Fail if upstream-notes.sh lets Chinese text or @mentions into our release notes.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

printf '%s\r\n' \
  '[中文](#cn-v1) | [English](#en-v1)' \
  '<h3 id="cn-v1">新增功能</h3>' \
  '- 功能。 @alice' \
  '<h3 id="en-v1">English</h3>' \
  '### Bug Fixes' \
  '- Fix thing. by @alice, @bob' > "$work/bilingual.md"

printf '%s\n' '### Notes' '- Old Chinese line 修复' '- English line' > "$work/fallback.md"

en=$("$ROOT/scripts/upstream-notes.sh" "$work/bilingual.md")
[[ $en == *'### English'* && $en == *'Fix thing. by alice, bob'* ]]
[[ $en != *'@'* && $en != *'新增'* ]]

fallback=$(cat "$work/fallback.md" | "$ROOT/scripts/upstream-notes.sh" -)
[[ $fallback == *'English line'* ]]
[[ $fallback != *'修复'* ]]

echo "upstream-notes: ok"
