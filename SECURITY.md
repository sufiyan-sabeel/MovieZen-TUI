# Security policy

## Supported versions

MovieZen-TUI is a rolling release. Security fixes land on the latest release and
on `main`; older versions are not patched separately.

| Version | Supported |
| :--- | :--- |
| 0.3.x (latest) | yes |
| < 0.3 | no |

## Reporting a vulnerability

Please **do not open a public issue** for a security problem.

- Preferred: GitHub's private advisory form — repository → **Security** → *Report a vulnerability*.
- Or email **riyazckm065@gmail.com** with `MovieZen-TUI security` in the subject.

Helpful in the report: affected version (`moviezen --version`), platform and
architecture, a description of the impact, and the smallest reproduction you can
manage. If you have a suggested fix, say so; if not, that is fine.

**Never send credentials, tokens, cookies or media URLs that contain account
tokens.** They are not needed to reproduce anything in this project.

## What to expect

This is a volunteer project, so these are targets rather than promises:

| Stage | Target |
| :--- | :--- |
| Acknowledge the report | within 3 days |
| Initial assessment | within 7 days |
| Fix or mitigation for a confirmed high-severity issue | within 30 days |
| Public disclosure | coordinated with you, after a fix ships |

You will be credited in the advisory unless you ask otherwise.

## Scope

In scope — code that ships from this repository:

- the Rust application and its dependency tree;
- `install.sh` and `install.ps1` (download, checksum verification, PATH handling, uninstall);
- the npm wrapper `moviezen-tui` (asset resolution, SHA-256 verification, extraction, process launch);
- the update path (`src/updater/`), including artifact verification and refusal to update managed installs;
- GitHub Actions workflows in `.github/workflows/` (secret handling, script injection, untrusted input);
- the website and documentation published from this repository.

Out of scope:

- the content, availability or legality of third-party streams and providers that
  the application can talk to — report those to the provider;
- vulnerabilities in `mpv`, `VLC`, `IINA`, `yt-dlp`, `ffmpeg` or the terminal
  emulator — report them upstream;
- DRM circumvention requests: this project does not do that, and neither will it;
- findings that require an already-compromised machine or root on the host;
- missing hardening headers on the documentation site when no exploit follows.

## How the project handles secrets and downloads

- Binaries are only ever downloaded from this repository's own releases, and every
  archive is checked against the published `SHA256SUMS` before it is unpacked.
- The npm wrapper refuses to install a binary whose checksum is not listed.
- Tokens are read from GitHub Actions secrets and are never printed or committed.
- The project has no telemetry, and no code path sends local data anywhere except
  to the providers you explicitly choose to browse.
