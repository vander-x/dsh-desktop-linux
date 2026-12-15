#!/usr/bin/env bash
# Turn an upstream release body into English-only notes with @mentions unlinked.
set -euo pipefail

source=${1:--}
if [[ $source == - ]]; then body=$(cat); else body=$(<"$source"); fi
body=${body//$'\r'/}

# Upstream ships Chinese first and English under <h3 id="en-...">; keep only the English section.
if grep -q '<h3 id="en-' <<<"$body"; then
  body=$(awk '/<h3 id="en-/{found=1} found' <<<"$body")
  body=$(sed -E 's|^<h3 id="en-[^"]*">(.*)</h3>|### \1|' <<<"$body")
else
  # Older/English-only bodies: drop any lingering Chinese lines instead of shipping them.
  body=$(grep -vP '[\x{4e00}-\x{9fff}]' <<<"$body" || true)
fi

# A raw @user in our release notes would link, notify and credit upstream authors as contributors.
sed -E 's/(^|[[:space:],;(])@([A-Za-z0-9][A-Za-z0-9_-]*)/\1\2/g' <<<"$body"
