# DeepSeek Harness Desktop for Linux

[![build-appimage](https://github.com/vander-x/dsh-desktop-linux/actions/workflows/build.yml/badge.svg)](https://github.com/vander-x/dsh-desktop-linux/actions/workflows/build.yml)
[![latest release](https://img.shields.io/github/v/release/vander-x/dsh-desktop-linux?label=download&sort=semver)](https://github.com/vander-x/dsh-desktop-linux/releases/latest)
[![platform](https://img.shields.io/badge/platform-linux%20x86__64-blue)](https://github.com/vander-x/dsh-desktop-linux#requirements)
[![license](https://img.shields.io/badge/app%20code-MIT-green)](https://github.com/deepseek-ai/deepseek-harness)

Unofficial **Linux distribution** of [DeepSeek Harness Desktop](https://github.com/deepseek-ai/deepseek-harness): upstream code packaged as a single AppImage and published here because DeepSeek only ships installers for macOS and Windows.

Since `dsh-v0.3.0-rc.2`, the upstream repository carries its own Linux support — `electron-builder` `linux: AppImage` target, sharp/Electron isolation, native LibreOfficeKit prebuilts, packaging scripts and smoke checks. This repository no longer ports anything; it builds upstream releases, adds two small desktop-integration fixes, verifies the result and publishes it.

- **Upstream code, tiny patch** — one file patched (tray icon + `dsh://` deep links), explained below.
- **Reproducible** — pinned upstream tag, patch applied on a clean checkout, build in public CI.
- **Auditable** — every claim in this README has the command that proves it.
- **Verified before publishing** — no release is produced from a developer machine; CI runs the packaged smoke and the AppImage check first.
- **Verifiable** — `install.sh` refuses an asset whose sha256 does not match the release, and CI attaches a build-provenance attestation. The build job runs with a read-only token; only the release job can write.
- **Self-updating repository** — a daily workflow checks `@deepseek-ai/dsh@latest` and publishes a new release when upstream moves.

---

## Quick start

```sh
# One line: fetch, verify sha256, install the launcher and the desktop entry
# (needs curl, jq and sha256sum)
curl -fsSL https://raw.githubusercontent.com/vander-x/dsh-desktop-linux/master/install.sh | bash

# Or manually, from https://github.com/vander-x/dsh-desktop-linux/releases/latest
chmod +x deepseek-harness-*-x86_64-unsigned.AppImage
./deepseek-harness-*-x86_64-unsigned.AppImage
```

If your kernel disables unprivileged user namespaces, upstream's `AppRun` disables Chromium's
sandbox automatically; `--no-sandbox` also works (see [Known limitations](#known-limitations)).

Then open **DeepSeek Harness** from the application menu, or run `dsh-desktop`. A `dsh://open` link
(for example from a browser) starts the app, or raises the running window.

First launch asks you to **sign in** to a DeepSeek account or paste an API key; that credential is what the agent uses. Without it the runtime stops with `MISSING_CREDENTIAL`, by design.

## Requirements

Measured from the shipped binaries with `objdump -T` and `ldd`, not guessed:

| Dependency | Needed | Where it comes from |
| --- | --- | --- |
| glibc | 2.32 | highest symbol version across `deepseek-harness` and unpacked native modules (`sherpa-onnx`) |
| libstdc++ | `GLIBCXX_3.4.29` (GCC 11+) | `deepseek-harness`, `sharp` and native modules |
| Desktop stack | GTK3, NSS, ALSA, ATK, Cairo | `ldd deepseek-harness` |
| Display | X11 or Wayland | Electron |
| FUSE | `/dev/fuse` (or `--appimage-extract-and-run`) | static AppImage runtime |
| Architecture | x86_64 | only `linux-x64` is built |

Works on Ubuntu 22.04+, Debian 12+, Fedora 35+, openSUSE Tumbleweed, Arch, Mint 21+.
Does not work on glibc < 2.32 (Debian 11, Ubuntu 20.04), headless servers, or ARM.

## How the distribution works

```
        ┌──────────────────────────────┐
        │ npm view @deepseek-ai/dsh    │  resolves the release to build
        │   @latest → 0.3.0-rc.2       │  (tag: dsh-v0.3.0-rc.2)
        └──────────────┬───────────────┘
                       ▼
        ┌──────────────────────────────┐
        │ git clone --branch <tag>     │  pristine upstream checkout
        └──────────────┬───────────────┘
                       ▼
        ┌──────────────────────────────┐
        │ git apply patches/           │  1 file: tray icon + deep links
        │   linux-x64.patch            │
        └──────────────┬───────────────┘
                       ▼
        ┌──────────────────────────────┐
        │ pnpm install --frozen-lockfile│
        │ package:linux:x64 --unsigned │  upstream build → runtime → AppImage
        └──────────────┬───────────────┘
                       ▼
        ┌──────────────────────────────┐
        │ packaged smoke               │  node, sharp, pty, pnpm, Office,
        │ (upstream, runs in Electron) │  CLI plugin install/remove
        └──────────────┬───────────────┘
                       ▼
        ┌──────────────────────────────┐
        │ verify-appimage.sh           │  extract, dump config, boot window
        └──────────────┬───────────────┘
                       ▼
              GitHub Release (v<version>)
```

`scripts/build.sh` is the packaging recipe the workflow runs; CI also installs `xvfb`, pnpm and Node
beforehand. A local build needs the Node and pnpm versions upstream pins (`engines` and
`packageManager`), plus `shellcheck` for the preflight checks and `xvfb-run` for headless
`verify-appimage.sh`. Locally:

```sh
scripts/build.sh                 # builds whatever npm "latest" points to
scripts/build.sh dsh-v0.3.0-rc.2 # or an explicit upstream tag
scripts/verify-appimage.sh dist/*.AppImage
```

## Project layout

```
.
├── .github/workflows/build.yml    daily check + manual dispatch, builds and publishes the release
├── patches/linux-x64.patch        one-file desktop-integration patch (tray + deep links)
├── scripts/build.sh               clone upstream → patch → install → package → dist/
├── scripts/verify-appimage.sh     extract, dump config and boot a produced AppImage
├── scripts/check-patch.sh         static guards on the patch (lockfile, secrets, paths)
├── scripts/update-patch.sh        regenerate the patch from the working checkout
├── scripts/upstream-notes.sh      English-only release notes without @mentions
├── scripts/test-upstream-notes.sh preflight test for the notes scrubber
├── install.sh                     downloads the latest release, verifies sha256, installs launcher
├── STATUS.md                      current state and known pending items
└── README.md
```

The upstream checkout with its build dependencies lives in `.build/` (several GB after a build); the
411 MB AppImage lives in `dist/`. Both are git-ignored.

## What the patch changes

Upstream builds the AppImage itself; the patch only adds what a Linux desktop session expects beyond it.

| File | Change | Why it is needed |
| --- | --- | --- |
| `apps/desktop/src/main.ts` | show the tray icon on Linux using the shipped PNG; route `dsh://` URLs from a second launch | upstream only creates the tray on Windows and only reads protocol URLs from macOS `open-url`; Linux passes them as argv to `second-instance` |

Full diff: `patches/linux-x64.patch` (+15 −3 in one file; the rest is diff context). Everything else the
earlier port needed — `linux-x64` target, `deepseek-harness` executable name, native Office engine,
sharp/Electron isolation — is upstream since `dsh-v0.3.0-rc.2`.

## Audit it yourself

```sh
# 1. The patch applies to a pristine upstream tag
git clone --depth 1 --branch dsh-v0.3.0-rc.2 https://github.com/deepseek-ai/deepseek-harness.git up
git -C up apply --check patches/linux-x64.patch     # silent = clean

# 2. The patch touches only desktop plumbing, never product logic
grep '^diff --git' patches/linux-x64.patch | wc -l   # 1
grep -E '^\+.*(eval|exec\(|child_process|https?://)' patches/linux-x64.patch | wc -l

# 3. The artifact is a real AppImage with the expected runtime
scripts/verify-appimage.sh dist/*.AppImage
# → cli: dump-config ok (1419 lines)
# → office: native LibreOfficeKit (linux-x64-glibc)
# → boot: window opened and Host is serving

# 4. The published asset matches the hash the installer checks, and CI can prove it built it
gh release view --repo vander-x/dsh-desktop-linux --json assets \
  --jq '.assets[] | "\(.digest) \(.name)"'
gh attestation verify deepseek-harness-*-x86_64-unsigned.AppImage \
  --repo vander-x/dsh-desktop-linux
```

The CI log of any release contains the upstream packaged smoke output, including native modules and
the Office round trip (DOCX/XLSX/PPTX → PDF), because the packaging pipeline runs them before publishing.
Release notes copy only the English half of the upstream changelog and strip `@` from mentions, so
upstream authors are not credited as contributors or notified from this repository.

## Updating

The repository tracks upstream releases by itself:

- `schedule: 0 6 * * *` (03:00 in UTC−3) reads `npm view @deepseek-ai/dsh@latest`, and if that version
  has no release yet, rebuilds and publishes `v<version>`.
- GitHub disables scheduled runs after 60 days without repository activity; re-enable under
  *Actions → build-appimage* or push any commit.
- Manual rebuild: `gh workflow run build.yml -R vander-x/dsh-desktop-linux`; add `-f force=true` to
  rebuild and republish a version that already has a release (the notes carry the new sha256).

Your installed copy does not auto-update (there is no public Linux feed). Re-run `install.sh`, or
download the new release.

## Known limitations

- **Unofficial and unsigned.** No Apple-style notarization, no DeepSeek signing key. If DeepSeek
  publishes an official Linux build, use theirs instead.
- **Chromium sandbox stays on where possible.** Electron uses unprivileged user namespaces, so the
  AppImage runs sandboxed even without a SUID `chrome-sandbox`; upstream's `AppRun` only disables
  the sandbox when the `unshare -Ur` probe fails. Verify with `Seccomp: 2` in
  `/proc/<renderer>/status`. On systems where user namespaces are disabled, start it with
  `--no-sandbox` explicitly.
- **Office runs natively.** Upstream pins `@deepseek-ai/libreoffice-kit` 0.2.5, which ships the
  `linux-x64-glibc` prebuilt engine, so DOCX/XLSX/PPTX conversion uses LibreOfficeKit instead of
  WebAssembly. `verify-appimage.sh` prints which engine the artifact carries.
- **Login shell probe timeout.** The desktop reads your login-shell environment with a 10 s timeout;
  under heavy machine load that read can time out and the terminal opens with the inherited
  environment instead. It did not reproduce on an idle host (164 ms).

## FAQ

| Question | Answer |
| --- | --- |
| Is this official? | No. It is a community distribution of DeepSeek's MIT-licensed app. |
| Where do the binaries come from? | GitHub Actions builds them from the upstream tag named in each release. Workflow, patch and scripts are all here. |
| Does it phone home? | It runs DeepSeek's own app, so upstream telemetry settings apply. `DSH_TELEMETRY_MODE=DISABLED` turns it off. |
| Can I keep using my DeepSeek account? | Yes — the app signs in normally. An API key also works. |
| Why not just use the web app? | This is the desktop shell: local files, terminal, tray, background tasks. Same UI, real process. |
| Will my plugins work? | Yes: the Host runs in Electron's Node mode upstream, so Electron APIs from the Host process work too. |

## License and credits

All application code belongs to DeepSeek AI and is MIT licensed
([deepseek-ai/deepseek-harness](https://github.com/deepseek-ai/deepseek-harness)). This repository
contains only the packaging workflow, build/verify/install scripts, and the one-file
desktop-integration patch.
