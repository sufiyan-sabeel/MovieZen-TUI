# Installation

MovieZen-TUI is available across macOS (arm64 + x86_64 archives, plus a Universal archive for the in-app updater), Linux (x86_64, arm64, armv7, such as Raspberry Pi OS), Windows (x64 + arm64), and Android (Termux, arm64).

> [!IMPORTANT]
> The direct installers require `openssl` (OpenSSL 3+) to verify the release signature and refuse to install without it: `brew install openssl@3` (macOS), `sudo apt install openssl` (Debian/Ubuntu), `pkg install openssl` (Termux), or Git for Windows / `winget install ShiningLight.OpenSSL.Light` on Windows (`PATH`).

---

## macOS and Linux

### Homebrew (macOS)

If you have [Homebrew](https://brew.sh/):

```bash
brew tap sufiyan-sabeel/moviezen-tui https://github.com/sufiyan-sabeel/MovieZen-TUI
brew install moviezen-tui
```

> [!NOTE]
> If Homebrew prompts for tap verification on initial install, run `brew trust sufiyan-sabeel/moviezen-tui`.

### Direct Terminal Script

No package manager required. Open Terminal and run:

```bash
curl -fsSL https://github.com/sufiyan-sabeel/MovieZen-TUI/releases/latest/download/install.sh | bash
```

---

## Windows

### Scoop Package Manager (Recommended)

If you have [Scoop](https://scoop.sh/):

```powershell
scoop bucket add moviebox https://github.com/sufiyan-sabeel/MovieZen-TUI
scoop install moviezen-tui
```

### Direct PowerShell Script

No package manager required. Open PowerShell and run:

```powershell
irm https://github.com/sufiyan-sabeel/MovieZen-TUI/releases/latest/download/install.ps1 | iex
```

> SmartScreen prompt: If Windows displays *"Windows protected your PC"*, click More info -> Run anyway.

---

## Android (Termux)

Open Termux and run:

```bash
pkg update && pkg install -y curl tar openssl termux-tools termux-am
curl -fsSL https://github.com/sufiyan-sabeel/MovieZen-TUI/releases/latest/download/install.sh | bash
termux-setup-storage
```

> [!IMPORTANT]
> Video playback on Android launches through your installed external media player (such as VLC, Just Player, or MX Player).

---

## Cargo (Crates.io)

Install directly using Cargo:

```bash
cargo install moviezen-tui --locked
```

---

## Compile from Source

Clone the repository and build the release binary:

```bash
git clone https://github.com/sufiyan-sabeel/MovieZen-TUI.git
cd MovieZen-TUI
cargo build --release --locked
```

The compiled binary will be located at `target/release/moviezen`.

---

## Verify Release Integrity

All release assets include cryptographically signed SHA-256 checksums and GitHub provenance attestations:

```bash
sha256sum -c SHA256SUMS --ignore-missing
gh attestation verify <archive-file> -R sufiyan-sabeel/MovieZen-TUI
```

---

## Updating

From the app itself (direct installs only):

```bash
moviezen update
```

Or re-run the installer (`curl ... | bash` / `irm ... | iex`); when the
latest version is already installed it offers reinstall / uninstall / exit
(default: exit). Automation: pass `bash -s -- --yes` (or `.\install.ps1 -Yes`
in PowerShell) to skip prompts, and `MOVIEZEN_INSTALL_DIR` to choose the
install directory without flags. `--install-dir <path>` (`--dir` alias) does
the same in shell.

Homebrew, Scoop, and Cargo installs update through their package manager;
the app prints that command instead of updating itself.

## Uninstallation

From the binary itself (direct installs):

```bash
moviezen uninstall            # asks for confirmation, removes Unix PATH entries
moviezen uninstall --purge    # also delete config, data and cache
moviezen uninstall --yes      # non-interactive (scripts)
```

Or re-run your original install command (`curl ... | bash` or `irm ... | iex`)
and choose Uninstall when prompted. On Windows, use `.\install.ps1 -Uninstall`
to also remove the User PATH entry (add `-Purge` to remove config/data).

### Package Managers

```bash
brew uninstall moviezen     # Homebrew (macOS)
scoop uninstall moviezen    # Scoop (Windows)
cargo uninstall moviezen    # Cargo
```
