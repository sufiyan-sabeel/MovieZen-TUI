# Getting help

## Read this first

- **Documentation:** <https://sufiyan-sabeel.github.io/MovieZen-TUI/docs/> — installation, configuration, keybindings, providers, players, downloads, TV mode, troubleshooting.
- **Install problems:** `docs/installation.md` and `docs/cross-platform.md`.
- **Debugging:** `MOVIEZEN_LOG=debug moviezen`, then `docs/debugging.md` for where the log lives.

## Asking a question

Open a [discussion or issue](https://github.com/sufiyan-sabeel/MovieZen-TUI/issues/new/choose)
and include:

1. `moviezen --version` output.
2. OS and architecture (`uname -a`, or Windows version and `PROCESSOR_ARCHITECTURE`).
3. Terminal emulator and whether posters render.
4. Which player you use (`mpv`, `VLC`, `IINA`, Android intent).
5. What you did, what you expected, what happened — with the full error text.

Please do not paste authentication tokens, cookies or signed media URLs.

## Reporting a bug

Use the bug report template. A report without a version and an error message
usually cannot be acted on.

## Requesting a feature

Use the feature request template. Explain the problem, not only the solution —
that is what makes a change worth maintaining.

## Security issues

Never in a public issue. See [SECURITY.md](SECURITY.md).

## What is out of scope

Provider content and availability, DRM, and bugs inside `mpv`/`VLC`/`IINA`/`yt-dlp`
belong upstream. This project is a terminal interface, not a media host.
