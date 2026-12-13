# Upstream synchronization — audit and compatibility report

Phase 1 audit of the repository as it stood before the synchronization pipeline
was implemented, plus the validation evidence for what was built.

Audit date: 2026-11-25. Repository: `sufiyan-sabeel/MovieZen-TUI`.
Upstream: `mesamirh/MovieBox-Tui`.

## 1. Repository structure

| Path | Contents | MovieZen-specific? |
| :--- | :--- | :--- |
| `src/` | Rust application: `tui/`, `providers/`, `updater/`, `player.rs`, `config.rs`, `branding.rs` | partly — `branding.rs` is new, several files renamed |
| `tests/` | 15 integration test files exercising the real application | renamed only |
| `npm/` | npm distribution wrapper (`bin/`, `lib/`, `test/`, licences) | entirely new |
| `docs/` | mdBook source plus `UPSTREAM_SYNC.md`, `custom-changes.md`, `npm.md` | new pages added |
| `.github/workflows/` | `ci.yml`, `release.yml`, `publish.yml`, `manifests.yml`, `pages.yml`, `stale.yml`, `incomplete-issue.yml`, `upstream-sync.yml`, `release-prep.yml` | `upstream-sync.yml`, `release-prep.yml` new |
| `.github/scripts/` | branding guard, sync algorithm, sync self-test, version bump, metadata validator | entirely new |
| `Formula/`, `bucket/` | Homebrew formula and Scoop manifest | renamed and re-pointed |
| `install.sh`, `install.ps1` | cross-platform installers | rebranded |

## 2. Remotes, default branch, baseline

| Item | Value |
| :--- | :--- |
| `origin` | `https://github.com/sufiyan-sabeel/MovieZen-TUI.git` |
| `upstream` | `https://github.com/mesamirh/MovieBox-Tui.git` |
| Upstream default branch | `main` (resolved dynamically with `git ls-remote --symref`) |
| Upstream head at audit time | `b901738b56170c278b35468c32ade32b9de1890d` — "chore(dist): update formula and scoop manifest to v0.1.30" |
| Baseline | `b901738…` — identical to upstream head, so the first scheduled run reports `noop` until upstream moves |
| Upstream tags present | up to `v0.1.30` |
| Fork point | `b901738` (upstream v0.1.30), rebranded in one commit |

## 3. MovieZen-specific modifications

Summarised here; the authoritative list is `docs/custom-changes.md`.

| Surface | Modification |
| :--- | :--- |
| Crate metadata | `name = "moviezen-tui"`, `[[bin]] name = "moviezen"`, lib `moviezen_tui` |
| Identity | `src/branding.rs` (wordmark, tagline, creator, installer logo, ASCII fallback) |
| Landing screen | renders `branding::wordmark()` |
| CLI | `moviezen` in `--help`/`--version`, new `--logo` flag |
| Storage | `APP_NAME = "moviezen"` with legacy `moviebox-tui` directory reuse |
| Environment | `MOVIEBOX_*` → `MOVIEZEN_*` |
| Update feed | `OWNER = "sufiyan-sabeel"`, `REPOSITORY = "MovieZen-TUI"` |
| Distribution | npm wrapper, rebranded installers, formula, Scoop manifest, release assets |
| Docs | README rewritten, `NOTICE`, `REBRANDING.md`, new docs pages |

## 4. Preserved upstream interfaces (do not rename)

`src/providers/moviebox/`, `ProviderKind::MovieBox`, provider slug `moviebox`,
`moviebox_enabled`, `moviebox_tracker.lua`, `moviebox_subs`, and the upstream
MIT/Apache-2.0 notices. The branding guard asserts that the provider module still
exists, so an upstream merge cannot quietly delete it.

## 5. Existing automation before this change

| Workflow | Trigger | Publishes? |
| :--- | :--- | :--- |
| `ci.yml` | pull request, push to `main` | no |
| `release.yml` | push to `Cargo.toml`, dispatch | yes, gated |
| `publish.yml` | after `release.yml` | crates.io, gated |
| `manifests.yml` | after `release.yml` | Homebrew/Scoop commit |
| `pages.yml` | docs changes | mdBook site |
| `upstream-sync.yml` (previous version) | daily, dispatch | no |

Versions at audit time: `Cargo.toml` 0.1.30, `npm/package.json` 0.1.30, formula
and Scoop manifest 0.1.30 — all consistent.

## 6. Compatibility risks identified

| Risk | Mitigation |
| :--- | :--- |
| An upstream merge restoring upstream branding in a code or packaging file | Branding guard runs in CI and in the sync workflow; the pull request is a draft when it fails |
| An upstream merge dropping the npm wrapper or the installers | Metadata validator (34 assertions) covers both |
| A conflicting upstream refactor of `src/main.rs` or `src/config.rs` | Not auto-resolved: the run stops and files an issue |
| A `Cargo.lock` conflict leaving inconsistent pins | Auto-resolved by taking upstream's lock |
| An upstream change to the `moviebox` provider protocol | Kept as-is; only the guard and the test suite can catch a behavioural break |
| Duplicate or stale pull requests | One long-lived `automation/upstream-sync` branch, updated in place |
| Force-pushing over human work | The script refuses to touch a branch whose tip it did not author |
| Publishing by accident | Two gates: `publish_release` dispatch or the `MOVIEZEN_PUBLISH_ENABLED` variable, plus the `release` environment |

## 7. Validation

Executed locally on 2026-11-25 (Linux, bash 5, Node 20, git 2.x). Nothing has
been pushed to GitHub, so no Actions run has happened yet.

| Check | Result |
| :--- | :--- |
| `bash .github/scripts/test-upstream-sync.sh` | **35 assertions passed, 0 failed** across: nothing-to-do, clean merge, idempotent re-run, `FORCE_RESYNC` rebuild, mechanical `CHANGELOG.md` conflict, human-only `src/main.rs` conflict, invalid baseline fallback, refusal to overwrite a foreign branch, refusal of a dirty worktree |
| `node .github/scripts/validate-package-metadata.js` | 34 checks passed |
| `node .github/scripts/bump-version.js --next 0.1.30 minor` | `0.2.0`; a real bump rewrote all four manifests and the metadata validator still passed (then reverted) |
| `bash .github/scripts/verify-branding.sh` | ok; also verified it fails when upstream branding is injected |
| `node npm/test/smoke.js` | 11 checks passed (download, checksum, extract, exec, exit code, mismatch refusal, cache reuse) |
| `bash -n` on `install.sh`, `upstream-sync.sh`, `test-upstream-sync.sh`, `verify-branding.sh` | all parse |
| YAML parse of every workflow | ok |
| JSON parse of `npm/package.json`, `bucket/moviezen-tui.json`, `.github/upstream-sync.json` | ok |

Not validated: any real GitHub Actions execution, branch protection behaviour,
`gh pr create` against the live repository, and the `release` environment
approval — all of which need the repository to exist and the first run to happen.

## 8. Remaining limitations

1. The pipeline is implemented and locally tested but **has not run on GitHub**.
   The first scheduled or manual run is the real acceptance test.
2. Only `CHANGELOG.md` and `Cargo.lock` conflicts are mechanical. Expect a human
   touch whenever upstream rewrites `src/main.rs`, `src/config.rs` or the TUI.
3. Breaking-change detection is heuristic.
4. Upstream releases are not mirrored; MovieZen versioning stays independent by design.
5. `cargo audit` and `cargo test` need network access on the runner.
6. Publishing is triggered by a release-bump commit, an explicit dispatch, or `MOVIEZEN_PUBLISH_ENABLED`; a plain synchronization pull request never publishes.
