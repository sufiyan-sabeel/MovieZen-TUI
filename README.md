<div align="center">

```
███╗   ███╗ ██████╗ ██╗   ██╗██╗███████╗███████╗███████╗███╗   ██╗
████╗ ████║██╔═══██╗██║   ██║██║██╔════╝╚══███╔╝██╔════╝████╗  ██║
██╔████╔██║██║   ██║██║   ██║██║█████╗    ███╔╝ █████╗  ██╔██╗ ██║
██║╚██╔╝██║██║   ██║╚██╗ ██╔╝██║██╔══╝   ███╔╝  ██╔══╝  ██║╚██╗██║
██║ ╚═╝ ██║╚██████╔╝ ╚████╔╝ ██║███████╗███████╗███████╗██║ ╚████║
╚═╝     ╚═╝ ╚═════╝   ╚═══╝  ╚═╝╚══════╝╚══════╝╚══════╝╚═╝  ╚═══╝
───────────────────── ────────────────────
```

# MovieZen-TUI

**Your Terminal. Your Cinema. Your Zen.**

A modern, keyboard-first terminal media interface with cross-platform support.

Created by **Umaiz Sufiyan**

[ English ](README.md) • [ বাংলা ](README_BN.md) • [ हिन्दी ](README_HI.md) • [ Español ](README_ES.md)

[![CI](https://img.shields.io/github/actions/workflow/status/sufiyan-sabeel/MovieZen-TUI/ci.yml?branch=main&label=CI&logo=github&style=flat)](https://github.com/sufiyan-sabeel/MovieZen-TUI/actions/workflows/ci.yml)
[![npm](https://img.shields.io/npm/v/moviezen-tui.svg?logo=npm&style=flat)](https://www.npmjs.com/package/moviezen-tui)
[![License](https://img.shields.io/badge/license-MIT%2FApache--2.0-blue.svg?style=flat)](#license)

[![MovieZen-TUI demo: the landing screen, a title's details with its poster, and the subtitle picker](https://raw.githubusercontent.com/sufiyan-sabeel/MovieZen-TUI/main/assets/moviezen-demo.gif)](https://github.com/sufiyan-sabeel/MovieZen-TUI/blob/main/assets/moviezen-demo.mp4)

▶ **[Watch the demo with sound](https://github.com/sufiyan-sabeel/MovieZen-TUI/blob/main/assets/moviezen-demo.mp4)** — 10 seconds, 1280×720 MP4, 3.2 MB

</div>

## What's new in 0.4.0

Imported from upstream 0.1.31 and re-branded — same MovieZen-TUI, more of it:

- **CLI subcommands:** `moviezen update`, `moviezen uninstall [--purge] [--yes]` and `moviezen --doctor` for installation diagnostics.
- **Signed releases:** `SHA256SUMS.sig` (Ed25519) verification in both installers and the self-updater, with a per-release target matrix.
- **More platforms:** per-architecture macOS builds (`arm64`, `x64`, plus the universal archive) and Linux/Termux `armv7` on top of x64/arm64.
- **Offline resilience:** stale-cache fallback for homepage, search and details, tighter cache permissions (`0700`/`0600`) and poster cache size caps.
- **Terminal ergonomics:** bracketed paste, `Ctrl+Z` suspend, `Ctrl+O` provider popup, `Ctrl+A`/`E`/`K` editing, `Home`/`End`/`PageUp`/`PageDown`/`g`/`G` navigation, a `HighContrast` theme and two-press `d` to confirm history deletion.
- **Playback fixes:** `mpv`/`IINA` header forwarding, IINA DASH playback, Android intent header formatting, and resume guards.
- **Hardening:** stricter DASH manifest rewriting, loopback proxy target/redirect checks with per-session auth, atomic download resume metadata, and Windows reserved-filename handling.
- **Internals:** in-house rotating file logger (replacing `flexi_logger`), `hickory-resolver` 0.26, `overflow-checks` in release builds, and an SBOM plus signed checksums on every release.

## Features

- **Streaming:** Movies, TV series, anime, Asian dramas, and community Stremio addons across multiple native providers.
- **Live TV:** M3U playlist import with channel categories, EPG support, and search.
- **Resolution Picker:** Direct stream quality selection (`4K`, `1080p`, `720p`, `480p`, `Auto`) before playback.
- **Hardware Players:** Direct launch in `mpv`, `VLC`, or `IINA` with custom auth header and cookie forwarding.
- **Batch Downloader:** Multi-segment concurrent downloader with HTTP range pause and resume for episodes and full seasons.
- **Subtitle Picker:** Multi-language subtitle tracks extracted and selectable via an interactive picker before playback or download.
- **Terminal UI:** Vim navigation, mouse interaction, slash command palette (`/help`, `/settings`), and 9 built-in themes.
- **Cover Art:** Native Kitty, Sixel, and iTerm2 poster rendering with automatic text fallback.
- **Resume & Library:** Home deck with continue-watching timestamps, watch history, and favorites stored strictly on local disk. Zero telemetry.

## Prerequisites

- **Media Player:** `mpv`, `VLC`, or `IINA` (macOS) / any external video player (Android).
- **Posters:** Terminal with Sixel, Kitty, or iTerm2 support (Ghostty, Kitty, WezTerm, iTerm2, foot, Windows Terminal v1.22+).
- **DASH Downloads:** `yt-dlp` and `ffmpeg` (required only for MovieBox DASH downloads).

## Installation

### npm (any supported platform)

```bash
npx moviezen-tui
```

or install it globally to get both the `moviezen` and `moviezen-tui` commands:

```bash
npm install -g moviezen-tui
moviezen --version
```

The npm package is a thin wrapper: on first run it downloads the official MovieZen-TUI binary for your platform, verifies its SHA-256 checksum against the published `SHA256SUMS`, caches it, and hands the terminal to the native process. The application itself is Rust, not JavaScript.

### macOS & Linux

If you have [Homebrew](https://brew.sh/) on macOS:
```bash
brew tap sufiyan-sabeel/moviezen-tui https://github.com/sufiyan-sabeel/MovieZen-TUI
brew install moviezen-tui
```

> **Note:** If Homebrew prompts for tap verification on initial install, run `brew trust sufiyan-sabeel/moviezen-tui`.

Direct install via Terminal (macOS & Linux, no package manager needed):
```bash
curl -fsSL https://raw.githubusercontent.com/sufiyan-sabeel/MovieZen-TUI/main/install.sh | bash
```

The installer shows the MovieZen-TUI wordmark, detects your OS and architecture, offers install / update / uninstall / cancel when an existing copy is found, verifies the download checksum, and never escalates permissions unless a system directory actually needs it.

### Windows

If you have [Scoop](https://scoop.sh/) (recommended):
```powershell
scoop bucket add moviezen https://github.com/sufiyan-sabeel/MovieZen-TUI
scoop install moviezen-tui
```

Direct install via PowerShell (no package manager needed):
```powershell
irm https://raw.githubusercontent.com/sufiyan-sabeel/MovieZen-TUI/main/install.ps1 | iex
```

> **SmartScreen prompt:** If Windows displays *"Windows protected your PC"*, click **More info** → **Run anyway**.

### Android (Termux)
```bash
pkg update && pkg install -y curl tar termux-tools termux-am
curl -fsSL https://raw.githubusercontent.com/sufiyan-sabeel/MovieZen-TUI/main/install.sh | bash
termux-setup-storage
```

<details>
<summary><b>Cargo & Source Build</b></summary>

```bash
cargo install moviezen-tui --locked
```

From source:
```bash
git clone https://github.com/sufiyan-sabeel/MovieZen-TUI.git
cd MovieZen-TUI
cargo build --release --locked
```

</details>

<details>
<summary><b>Verify Release Integrity</b></summary>

```bash
sha256sum -c SHA256SUMS --ignore-missing
gh attestation verify <archive-file> -R sufiyan-sabeel/MovieZen-TUI
```

</details>

<details>
<summary><b>Uninstall</b></summary>

Re-run the install command (`curl ... | bash` or `irm ... | iex`) and select `2) Uninstall`.

Or via package manager:
```bash
brew uninstall moviezen-tui     # Homebrew
scoop uninstall moviezen-tui    # Scoop
cargo uninstall moviezen-tui    # Cargo
npm uninstall -g moviezen-tui   # npm
```

Your configuration and library are never touched by the uninstaller. Remove them yourself if you want a clean slate:

| Platform | Configuration | Data | Cache |
| :--- | :--- | :--- | :--- |
| Linux / macOS / Termux | `~/.config/moviezen/` | `~/.local/share/moviezen/` | `~/.cache/moviezen/` |
| Windows | `%APPDATA%\moviezen\` | `%APPDATA%\moviezen\` | `%LOCALAPPDATA%\moviezen\` |

</details>

## Supported platforms

| Platform | Architecture | Binary | npm wrapper |
| :--- | :--- | :--- | :--- |
| Linux | x64 | `MovieZen_Linux_x64.tar.gz` | yes |
| Linux | arm64 | `MovieZen_Linux_arm64.tar.gz` | yes |
| Linux | armv7 (32-bit ARM) | `MovieZen_Linux_armv7.tar.gz` | yes |
| macOS | arm64 (Apple Silicon) | `MovieZen_macOS_arm64.tar.gz` | yes |
| macOS | x64 (Intel) | `MovieZen_macOS_x64.tar.gz` | yes |
| macOS | universal (both) | `MovieZen_macOS_Universal.tar.gz` | — (built when a macOS runner is available) |
| Windows | x64 | `MovieZen_Windows_x64.zip` | yes |
| Windows | arm64 | `MovieZen_Windows_arm64.zip` | yes |
| Android (Termux) | arm64 | `MovieZen_Android_arm64.tar.gz` | yes, when the npm runtime works under Termux |
| Android (Termux) | armv7 (32-bit ARM) | `MovieZen_Android_armv7.tar.gz` | yes, when the npm runtime works under Termux |

The Linux and Android builds are static (musl / NDK), so no runtime libraries are needed. The armv7 builds target 32-bit ARM userlands: `armv7l`, and `armv8l` when a 64-bit SoC runs a 32-bit OS (for example Raspberry Pi OS 32-bit). ARMv6 devices (Raspberry Pi 1, Zero) cannot run them — use `cargo install moviezen-tui --locked` there.

Windows on 32-bit ARM is not built: Rust has no stable standard library for it. macOS is universal, so there is no separate 32-bit build. Other architectures are not claimed until a verified build exists, and the npm wrapper refuses unsupported targets instead of guessing.

## Usage

```bash
moviezen                    # start the interface
moviezen --help             # options, environment variables
moviezen --version          # version
moviezen --logo             # print the MovieZen-TUI wordmark and exit
moviezen --doctor           # print installation diagnostics
moviezen update             # check for, download and install the latest release
moviezen uninstall          # remove the binary (--purge also deletes config/data)
```

Inside the interface:

- Type to search, press `Enter` to play.
- Press `?` for the full keybinding list, or type `/settings` for preferences.
- Slash commands: `/settings`, `/config`, `/browse`, `/history`, `/favorites`, `/clear`, `/help`, `/list`, `/exit`.

## Keyboard shortcuts

| Key | Action |
| :--- | :--- |
| `j` / `k` or `↓` / `↑` | Move down / up |
| `h` / `l` or `←` / `→` | Switch pane / section |
| `g` / `G` | Jump to top / bottom |
| `Enter` | Open details, play, or confirm |
| `/` | Focus the search box |
| `?` | Keybinding help |
| `f` | Favorite the selected title |
| `d` | Download the selected title or episode |
| `Tab` / `Shift+Tab` | Cycle content mode and provider |
| `q` / `Esc` | Go back, or quit from the landing screen |

The complete, always-current list lives in [docs/controls.md](docs/controls.md).

## Configuration

Settings live in `config.json` inside your platform configuration directory and are editable from `/settings`. Environment variables override individual settings:

| Variable | Purpose |
| :--- | :--- |
| `MOVIEZEN_LOG` | Log level (`off`, `error`, `warn`, `info`, `debug`, `trace`) |
| `MOVIEZEN_THEME` | Theme name (`catppuccin`, `dracula`, `nord`, …) |
| `MOVIEZEN_PLAYER` | Preferred player (`mpv`, `iina`, `vlc`, `android`) |
| `MOVIEZEN_MPV_PATH`, `MOVIEZEN_VLC_PATH`, `MOVIEZEN_IINA_PATH` | Custom player binary paths |
| `MOVIEZEN_CONFIG_DIR`, `MOVIEZEN_DATA_DIR`, `MOVIEZEN_CACHE_DIR` | Override storage locations |
| `MOVIEZEN_NO_IMAGE` | Disable poster image queries (`1`/`true`) |
| `MOVIEZEN_IMAGE_PROTOCOL` | Force a graphics protocol (`kitty`, `sixel`, `iterm2`, `none`) |
| `MOVIEZEN_CELL_SIZE` | Override terminal cell size as `WxH` |
| `MOVIEZEN_ASCII_LOGO` | Force the plain-ASCII wordmark (`1`) |

Full reference: [docs/config.md](docs/config.md).

### Upgrading from MovieBox-Tui

MovieZen-TUI reuses an existing `~/.config/moviebox-tui`, `~/.local/share/moviebox-tui` or `~/.cache/moviebox-tui` directory while no MovieZen directory exists yet, so your settings, history and favorites carry over on the first run. Environment variables were renamed from `MOVIEBOX_*` to `MOVIEZEN_*`; update any that you set yourself.

## Updating

- **npm:** `npm update -g moviezen-tui`
- **Homebrew:** `brew upgrade moviezen-tui`
- **Scoop:** `scoop update moviezen-tui`
- **Cargo:** `cargo install moviezen-tui --locked --force`
- **Install script:** re-run it; it detects the installed version and offers update, uninstall or exit.

In-app auto-update checks the MovieZen-TUI release feed (never the upstream project's) and can be disabled in `/settings`.

## Troubleshooting

| Symptom | Fix |
| :--- | :--- |
| No posters, only text | Your terminal needs Kitty, Sixel or iTerm2 graphics. Try `MOVIEZEN_IMAGE_PROTOCOL=kitty` or accept the text fallback. |
| `moviezen: command not found` after the install script | Restart the shell, or `source ~/.bashrc` / `~/.zshrc` — the installer adds the binary directory to `PATH`. |
| Video opens in nothing | Install `mpv`, `VLC` or `IINA`, then set it in `/settings` or with `MOVIEZEN_PLAYER`. |
| Downloads fail with `403` | Streams are token-bound; retry from the details screen so fresh headers are forwarded. |
| Termux binary is rejected | Install through `pkg install -y rust clang && cargo install moviezen-tui --locked`. |
| Garbled wordmark | Your terminal lacks box-drawing glyphs: set `MOVIEZEN_ASCII_LOGO=1`. |
| Debug logging | `MOVIEZEN_LOG=debug moviezen`, then read the log path printed in [docs/debugging.md](docs/debugging.md). |

## Upstream synchronization policy

MovieZen-TUI is a fork of [MovieBox-Tui](https://github.com/mesamirh/MovieBox-Tui) by Samir (`mesamirh`). It tracks upstream deliberately:

- `upstream` stays a permanent Git remote; the default branch is resolved dynamically and the last synchronized commit is recorded in `.github/upstream-sync.json`.
- A daily workflow (`.github/workflows/upstream-sync.yml`, plus manual dispatch with `upstream_ref`, `force` and `dry_run`) detects new upstream commits.
- Upstream changes arrive as one **integration pull request** on `automation/upstream-sync`, never as a direct push to `main` and never as an automatic release.
- Only demonstrably mechanical conflicts (`CHANGELOG.md`, `Cargo.lock`) are resolved automatically. Anything else stops the sync and opens an issue with a recovery recipe.
- A branding guard plus 34 package-metadata assertions and the full test suite decide whether the pull request is ready or a draft.
- After a merge, `release-prep.yml` derives the semantic version bump and opens a version-bump pull request.
- **Safe mode:** the automation never merges itself. Publishing happens only from a release-bump commit (`chore(release): vX.Y.Z`), an explicit `publish_release` dispatch, or the `MOVIEZEN_PUBLISH_ENABLED` repository variable.
- Custom files and modifications are listed in [docs/custom-changes.md](docs/custom-changes.md); the audit and validation evidence is in [docs/UPSTREAM_AUDIT.md](docs/UPSTREAM_AUDIT.md).

Details: [docs/UPSTREAM_SYNC.md](docs/UPSTREAM_SYNC.md) — pipeline, checks, permissions and recovery.

## Documentation

Website: <https://sufiyan-sabeel.github.io/MovieZen-TUI/> — documentation: <https://sufiyan-sabeel.github.io/MovieZen-TUI/docs/>.

Full documentation lives in [`docs/`](docs/):

| Guide | Description |
| :--- | :--- |
| [Keyboard & Controls](docs/controls.md) | Keybindings, vim navigation, and shortcuts |
| [Configuration](docs/config.md) | Settings, themes, and environment variables |
| [Content Providers](docs/providers.md) | Native scrapers (MovieBox, 4KHDHub, Dramachi, BDIX) |
| [Stremio Addons](docs/addons-mode.md) | Community addon configuration and streaming |
| [Hardware Players](docs/players.md) | Player detection, launch options, and flags |
| [Live TV & IPTV](docs/tv-mode.md) | M3U playlist import and channel streaming |
| [Batch Downloads](docs/downloads.md) | HTTP range engine, pause, and resume |
| [Upstream Sync](docs/UPSTREAM_SYNC.md) | How upstream improvements reach MovieZen-TUI |
| [Upstream Audit](docs/UPSTREAM_AUDIT.md) | Audit of the fork and the synchronization pipeline |

## Contributing

Review [CONTRIBUTING.md](CONTRIBUTING.md) before submitting pull requests. Report bugs via [GitHub Issues](https://github.com/sufiyan-sabeel/MovieZen-TUI/issues).

## Privacy

Zero telemetry, analytics, or user tracking. History, favorites, and configuration remain on your disk.

## Release integrity

Every release publishes `SHA256SUMS`, and both installers and the in-app updater
verify the archive against it before anything is unpacked. Releases can also carry
an Ed25519 signature (`SHA256SUMS.sig`); when it is present it is verified against
the pinned key below, and when it is absent the installer says so and continues
with SHA-256 only.

<details>
<summary>Pinned release-signing key</summary>

```
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
-----END PUBLIC KEY-----
```

This is a placeholder: MovieZen-TUI has not yet generated its own signing key, so
releases are checksum-verified but unsigned. To enable signatures, generate an
Ed25519 key pair, add the private half as the `UPDATE_SIGNING_KEY` repository
secret, and replace `dist/pubkey.pem`, the constant in `src/updater/verify.rs` and
the key blocks in `install.sh` / `install.ps1` with the public half.

</details>

## License and attribution

Dual-licensed under [MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), the same terms as the upstream project.

MovieZen-TUI is derived from [MovieBox-Tui](https://github.com/mesamirh/MovieBox-Tui) (MIT OR Apache-2.0), created by Samir (`mesamirh`). The upstream copyright notices are preserved in [LICENSE-MIT](LICENSE-MIT), [LICENSE-APACHE](LICENSE-APACHE) and [NOTICE](NOTICE). The `moviebox` provider module, its wire protocol and provider identity are upstream compatibility interfaces and are kept unchanged.

## Disclaimer

MovieZen-TUI does not host or store media. It plays publicly available streams. Users must comply with local laws.
