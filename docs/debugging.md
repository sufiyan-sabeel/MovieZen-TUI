# Debugging & Logging

The app writes a sanitized log file so full errors, URLs, and statuses are available even though the TUI only shows a short status line.

## Log location & rotation

- **macOS:** `~/Library/Application Support/moviezen/logs/`
- **Windows:** `%LOCALAPPDATA%\moviezen\logs\`
- **Linux:** `$XDG_DATA_HOME/moviezen/logs/` (fallback: `~/.local/share/moviezen/logs/`)

The active file is `moviezen_rCURRENT.log`. Logs rotate at 5 MB, keeping the current file plus 3 rotated files (`_r00000`–`_r00002`).

## Behavior & log levels

- Set the level with `MOVIEZEN_LOG` (`off|error|warn|info|debug|trace`). Default is `info` (`warn` and `error` lines are always recorded).
- Normal log lines go only to disk, keeping the terminal clean before alternate screen mode. Setup errors (if any) print to `stderr`.
- Version, OS, and the log path are written on startup.
- The panic hook logs the panic payload and stack backtrace, flushes buffers, and restores the terminal.
- `--version` and `--help` never create a log file.

## Privacy & sanitization

Logs are safe to paste into a GitHub issue:

- URLs are stripped to `scheme://host` (tokens, filenames, and query strings removed).
- Absolute paths are rewritten to `~` so your username does not appear.
- Headers, `Authorization`, search queries, and watch history are never logged.

## Reproducing an issue

1. Run with debug logging: `MOVIEZEN_LOG=debug moviezen`
2. Reproduce the problem (search, details, playback, download, or TV).
3. Grab `moviezen_rCURRENT.log` from the log directory above.
4. Open a GitHub issue with:
   - `moviezen --version`
   - OS and terminal (e.g., macOS + Ghostty, Windows + Windows Terminal, Termux)
   - Player used (for playback issues)
   - The log file

## Reading the log

Each line uses `[timestamp] LEVEL [module:line] message`. Check `ERROR` lines first; `WARN` lines show recoverable fallbacks (such as a rejected 4KHD mirror or missing subtitles).

## Quick checks & platform quirks

- **"Player unavailable":** No `mpv`, `VLC`, or `IINA` found; install one or set `MOVIEZEN_PLAYER`.
- **"no playable mirrors" on 4KHDHub:** All mirrors failed preflight; the log lists each mirror and rejection reason. Mirrors are probed in chunks of 3 and fail fast (`<4.5s`) when dead.
- **TV mode "no channels":** Playlists failed to load; the log names the failing source.
- **Loopback proxy routing:** Streams with auth headers (such as MovieBox signed cookies) route through the local HTTP proxy (`src/proxy.rs`) for `VLC`, `AndroidIntent`, and DASH `.mpd` playback.
- **MovieBox signing:** `src/providers/moviebox/crypto.rs` uses the mobile API's client-signing key and a generated device ID; treat that module as one unit.
- **Android / Termux intents:** `am` / `termux-am` forward `User-Agent`, `Referer`, and subtitles (`subtitles_location`/`subs`), whereas `termux-open` launches the raw URL directly.
- **Windows 11 Smart App Control:** Unsigned browser downloads carry `ZoneId=3`. `install.ps1` runs `Unblock-File`; for manual ZIP downloads, unblock the binary in File Properties or run `Unblock-File moviezen.exe`.
