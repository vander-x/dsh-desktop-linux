#!/usr/bin/env bash
# Verify a built AppImage without a model key: boot the Host and read its configuration.
# Usage: scripts/verify-appimage.sh dist/DeepSeek-Harness-*.AppImage
set -euo pipefail

IMAGE=$(realpath "${1:?pass the AppImage path}")
chmod +x "$IMAGE"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

cd "$WORK"
"$IMAGE" --appimage-extract >/dev/null 2>&1
APPDIR=$WORK/squashfs-root

# The bundled CLI runs the same runtime the desktop Host uses.
"$APPDIR/resources/runtime/cli/bin/dsh" --profile web --dump-config > "$WORK/dump.yml"
grep -q 'dsh-base' "$WORK/dump.yml"
echo "cli: dump-config ok ($(wc -l < "$WORK/dump.yml") lines)"

if [[ -d $APPDIR/resources/app.asar.unpacked/dsh/node_modules/@deepseek-ai/libreoffice-kit-linux-x64-glibc ]]; then
  echo "office: native LibreOfficeKit (linux-x64-glibc)"
else
  echo "office: WebAssembly fallback (no Linux engine at the pinned kit version)"
fi

boot() { # extra Electron flags, if the caller needs them
  "$APPDIR/deepseek-harness" "$@" > "$WORK/boot.log" 2>&1 &
  boot_pid=$!
  for _ in $(seq 1 60); do
    grep -q 'dsh web: http://127.0.0.1:' "$WORK/boot.log" && break
    kill -0 "$boot_pid" 2>/dev/null || break
    sleep 1
  done
  kill "$boot_pid" 2>/dev/null || true
  wait "$boot_pid" 2>/dev/null || true
}

# Boot the window and stop as soon as the Host reports its loopback URL, so a slow cold start is
# tolerated without paying the full timeout on every run.
if [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]; then
  boot
  # CI containers and Ubuntu 24.04 hosts with restricted user namespaces have no usable sandbox.
  if ! grep -q 'dsh web: http://127.0.0.1:' "$WORK/boot.log" &&
    grep -qE 'setuid_sandbox_host|SUID sandbox|namespace sandbox' "$WORK/boot.log"; then
    echo "boot: sandbox unavailable in this environment, retrying with --no-sandbox" >&2
    boot --no-sandbox
  fi
  if grep -qE 'desktop policy: unsupported platform|SIGSEGV|Cannot find module' "$WORK/boot.log"; then
    echo "boot: FAILED" >&2
    tail -20 "$WORK/boot.log" | sed -E 's/token=[^ ]+/token=<redacted>/' >&2
    exit 1
  fi
  # The Host prints this only after it is serving; a crash or a stuck readiness check never does.
  if ! grep -q 'dsh web: http://127.0.0.1:' "$WORK/boot.log"; then
    echo "boot: FAILED (Host never became ready)" >&2
    tail -20 "$WORK/boot.log" | sed -E 's/token=[^ ]+/token=<redacted>/' >&2
    exit 1
  fi
  echo "boot: window opened and Host is serving"
else
  echo "boot: no display, skipped"
fi
