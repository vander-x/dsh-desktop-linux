#!/usr/bin/env bash
# Install the newest AppImage published by this repository.
set -euo pipefail

REPO=${DSH_DESKTOP_REPO:-vander-x/dsh-desktop-linux}
DEST="$HOME/.local/opt/dsh-desktop"
RELEASE=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest")
URL=$(jq -r '.assets[] | select(.name | endswith(".AppImage")) | .browser_download_url' <<<"$RELEASE" | head -1)
DIGEST=$(jq -r --arg url "$URL" '.assets[] | select(.browser_download_url == $url) | .digest // empty' <<<"$RELEASE")

[[ -n $URL ]] || { echo "no AppImage in the latest release of $REPO" >&2; exit 1; }
# The asset is unsigned, so the digest published by the release API is the integrity check.
[[ $DIGEST == sha256:* ]] || { echo "release has no sha256 digest; refusing to run an unverified binary" >&2; exit 1; }

mkdir -p "$DEST" "$HOME/.local/bin" "$HOME/.local/share/applications"
# Write beside the target and rename: a running AppImage keeps its FUSE mount on the old inode.
curl -fsSL --proto '=https' --tlsv1.2 "$URL" -o "$DEST/dsh.AppImage.new"
ACTUAL="sha256:$(sha256sum "$DEST/dsh.AppImage.new" | cut -d' ' -f1)"
if [[ $ACTUAL != "$DIGEST" ]]; then
  rm -f "$DEST/dsh.AppImage.new"
  echo "digest mismatch: expected $DIGEST, got $ACTUAL" >&2
  exit 1
fi
chmod +x "$DEST/dsh.AppImage.new"
mv -f "$DEST/dsh.AppImage.new" "$DEST/dsh.AppImage"

# Keep Chromium's sandbox: Electron uses unprivileged user namespaces here. Systems without
# them cannot use the AppImage's non-SUID chrome-sandbox, so those users pass --no-sandbox explicitly.
rm -f "$HOME/.local/bin/dsh-desktop"
cat > "$HOME/.local/bin/dsh-desktop" <<EOF
#!/usr/bin/env bash
exec "$DEST/dsh.AppImage" "\$@"
EOF
chmod +x "$HOME/.local/bin/dsh-desktop"

cat > "$HOME/.local/share/applications/dsh-desktop.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=DeepSeek Harness
Comment=DeepSeek Harness desktop (unofficial Linux build)
Exec="$HOME/.local/bin/dsh-desktop" %U
Terminal=false
Categories=Development;
MimeType=x-scheme-handler/dsh;
StartupWMClass=deepseek-ai-dsh-desktop
EOF

xdg-mime default dsh-desktop.desktop x-scheme-handler/dsh 2>/dev/null || true

echo "installed: $DEST/dsh.AppImage ($(basename "$URL")) sha256 verified"

# The AppImage carries the 1024px product icon; without installing it the desktop entry shows a blank icon.
ICON_TMP=$(mktemp -d)
trap 'rm -rf "$ICON_TMP"' EXIT
if ! (cd "$ICON_TMP" && "$DEST/dsh.AppImage" --appimage-extract 'usr/share/icons/hicolor/1024x1024/apps/deepseek-harness.png' >/dev/null 2>&1); then
  echo "icon: extraction failed" >&2
fi
if [[ -f $ICON_TMP/squashfs-root/usr/share/icons/hicolor/1024x1024/apps/deepseek-harness.png ]]; then
  install -Dm644 "$ICON_TMP/squashfs-root/usr/share/icons/hicolor/1024x1024/apps/deepseek-harness.png" \
    "$HOME/.local/share/icons/hicolor/1024x1024/apps/deepseek-harness.png"
  echo "icon: installed"
else
  echo "icon: not found inside the AppImage" >&2
fi
