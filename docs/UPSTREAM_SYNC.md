# Upstream synchronization

MovieZen-TUI is a fork of [MovieBox-Tui](https://github.com/mesamirh/MovieBox-Tui).
Staying close to upstream is a first-class requirement: every upstream feature,
bug fix, performance improvement, security fix, platform addition, dependency
update and compatibility change should reach MovieZen-TUI in a form that keeps
MovieZen's identity intact.

This page documents the whole pipeline: monitoring, branch strategy, conflict
handling, required checks, release process, permissions, secrets and manual
recovery.

> **Safe mode is the default.** The automation opens pull requests and prepares
> release bumps; it never merges. A release is published only from a commit that
> is itself a release bump, from an explicit `publish_release` dispatch, or when
> `MOVIEZEN_PUBLISH_ENABLED` is set — never from an upstream synchronization.

## 1. Components

| Piece | Purpose |
| :--- | :--- |
| `.github/workflows/upstream-sync.yml` | Daily + manual monitoring. Runs the algorithm, the required checks, pushes `automation/upstream-sync` and opens/updates one pull request. |
| `.github/scripts/upstream-sync.sh` | The whole algorithm: baseline, merge, mechanical conflict resolution, reports. Testable without GitHub. |
| `.github/scripts/test-upstream-sync.sh` | Offline harness: 35 assertions over eight scenarios, using throwaway upstream/fork repositories. |
| `.github/upstream-sync.json` | Baseline: the last upstream commit that was merged. |
| `.github/scripts/verify-branding.sh` | Branding guard. Fails when upstream identity leaks into a code or distribution surface. |
| `.github/workflows/release-prep.yml` | After a merge to `main`, decides whether a release is warranted and opens a version-bump pull request. |
| `.github/scripts/bump-version.js` | Keeps `Cargo.toml`, `npm/package.json`, the Homebrew formula and the Scoop manifest in step. |
| `.github/scripts/validate-package-metadata.js` | 34 assertions that every distribution surface still describes MovieZen-TUI. |
| `.github/workflows/release.yml` | Builds the binaries and publishes the GitHub release and the npm package, behind an explicit approval. |

## 2. Remotes and baseline

- `origin` — `https://github.com/sufiyan-sabeel/MovieZen-TUI.git`
- `upstream` — `https://github.com/mesamirh/MovieBox-Tui.git` (added by the workflow, never written to)
- Baseline — `.github/upstream-sync.json`, advanced by every successful synchronization. When the file is missing, unreadable or points at a commit that is not in the repository, the algorithm falls back to `git merge-base` instead of failing.

## 3. Schedule

| Trigger | Behaviour |
| :--- | :--- |
| `schedule` — `17 3 * * *` (daily, 03:17 UTC) | Full run: synchronize, check, push, open or update the pull request. |
| `workflow_dispatch` | Same run on demand. Inputs: `upstream_ref` (branch or tag), `force` (ignore the baseline and rebuild the branch), `dry_run` (run everything, push nothing). |
| Concurrency group `upstream-sync` | Runs never overlap and are never cancelled mid-way. |

## 4. Branch strategy

- Everything happens on one long-lived automation branch, `automation/upstream-sync`, recreated from `main` on each run and updated in place. That is what keeps the pull request count at one.
- The branch is only force-pushed when its tip was written by this automation. If it contains commits from anyone else, the run stops with `refusing to overwrite it`.
- `main` is never written by the automation. `rebrand/moviezen-identity` holds the original rebranding as one reviewable unit.
- Nothing is ever deleted: no branch, no tag, no release.

## 5. What a run does

1. Resolve the upstream default branch with `git ls-remote --symref` — no hard-coded branch name.
2. Read the baseline; validate it; fall back to `git merge-base`.
3. Stop with `noop` when upstream is already an ancestor of `main`, or when there is nothing new since the baseline. `force: true` rebuilds the branch anyway (escape hatch for a closed pull request).
4. `git merge --no-ff upstream/<branch>`.
5. Resolve **only** mechanical conflicts automatically: `CHANGELOG.md` and `Cargo.lock` take the upstream version. Every other conflicting file stops the run.
6. On a real conflict: abort the merge, return to the starting branch, write the conflict report, and leave the repository untouched.
7. On success: write the reports (commits, changed files, potential breaking changes), then advance the baseline and commit it.
8. The workflow then runs the required checks, pushes the branch, and opens or updates the pull request.

Machine-readable outcome: `$OUT_DIR/result.env` with `STATUS` (`clean`, `noop`, `conflict`, `error`), `RANGE`, `UPSTREAM_HEAD`, `BASELINE`, `COMMIT_COUNT`, `MERGE_SHA`, `MECHANICAL_ONLY`. Exit codes: `0` clean or nothing to do, `3` conflict for a human, `1` error.

## 6. Conflict handling

| Conflict in | Handled how |
| :--- | :--- |
| `CHANGELOG.md` | Automatic: upstream version wins (the fork keeps its history in git, not in a merged changelog). |
| `Cargo.lock` | Automatic: upstream version wins, so dependency pins stay consistent with upstream's manifest. |
| Anything else | Stop. The merge is aborted, nothing is pushed, and an issue titled *"Upstream sync needs manual conflict resolution"* is opened (or commented on if one is already open) with the exact paths and a copy-paste recovery recipe. |

MovieZen-specific work is never silently discarded: the automation only ever
overwrites files it is allowed to overwrite, and the branding guard fails the run
if an upstream file reintroduces upstream identity.

## 7. Required checks

Run on the synchronization branch before the pull request is marked ready
(`Run required checks` step). Any failure opens the pull request as a **draft**:

| Check | Command |
| :--- | :--- |
| Branding guard | `bash .github/scripts/verify-branding.sh` |
| Installer syntax | `bash -n install.sh` |
| Synchronization self-test | `bash .github/scripts/test-upstream-sync.sh` |
| npm wrapper smoke test | `node npm/test/smoke.js` |
| Package metadata | `node .github/scripts/validate-package-metadata.js` |
| Formatting | `cargo fmt --all -- --check` |
| Build | `cargo check --locked` |
| Lints | `cargo clippy --all-targets --all-features --locked -- -D warnings` |
| Tests | `cargo test --locked` |
| Dependency audit | `cargo audit` |

The same checks run on every pull request through `.github/workflows/ci.yml`, so
a synchronization pull request is judged by exactly the same gate as normal work.

## 8. Pull request content

Every synchronization pull request states: upstream branch and head, previous
baseline, commit range, the imported upstream commits with links, the changed
files, the conflict report, potential breaking changes (heuristics over
`Cargo.toml`, `npm/package.json`, `src/config.rs`, `src/models.rs`,
`src/providers/models.rs`, the installers, removed `MOVIEZEN_*` variables and
removed public items), the checks table, and a test plan.

The title is `chore(sync): merge upstream <branch> (<date>)`. Only one such pull
request is open at a time: later runs update it and add a comment.

## 9. Release process

1. A synchronization (or any) pull request is merged into `main` by a human.
2. `release-prep.yml` runs. It decides whether a release is warranted (did any commit touch `src/`, `Cargo.toml`, `Cargo.lock`, `npm/`, the installers, `Formula/` or `bucket/`?), derives the bump from conventional commits (`feat` → minor, `!`/`BREAKING CHANGE` → major, otherwise patch), bumps every manifest with `bump-version.js`, validates the metadata and opens `automation/release` as a pull request.
3. A human merges the version-bump pull request.
4. `release.yml` builds the platform artifacts (x64, arm64 and armv7 for Linux, universal macOS, x64 and arm64 for Windows, arm64 and armv7 for Android), generates `SHA256SUMS`, attests provenance and publishes the GitHub release. Publishing happens when any of these is true: `publish_release` is dispatched, the repository variable `MOVIEZEN_PUBLISH_ENABLED` is `true`, or the pushed commit is itself a release bump (`chore(release): vX.Y.Z`).
5. The npm job publishes `moviezen-tui` with the same gate, skips a version that already exists on the registry, and verifies the published package afterwards.
6. `manifests.yml` mirrors the release into the Homebrew formula and the Scoop manifest.

Nothing republishes an existing version: the release workflow skips an existing
tag, and the npm job skips a version that `npm view` already resolves.

## 10. Required GitHub configuration

| Item | Value | Why |
| :--- | :--- | :--- |
| Actions permission | Read and write (Settings → Actions → General → Workflow permissions) | the sync pushes `automation/upstream-sync` |
| Branch protection on `main` | Require a pull request, require the `CI` checks, no force-push, no deletion | the automation must never write to `main` |
| Environment `release` | Required reviewers: you | second lock on publishing |
| Secret `NPM_TOKEN` | npm automation token | npm publishing |
| Secret `CARGO_REGISTRY_TOKEN` | optional | only if you also publish to crates.io |
| Variable `MOVIEZEN_PUBLISH_ENABLED` | unset in safe mode, `true` to publish every version bump | without it, only `chore(release): vX.Y.Z` bumps and explicit dispatches publish |
| Label `upstream-sync`, `release` | created once | pull request and issue labels (the workflows fall back gracefully when absent) |

Tokens are only ever read from `secrets` and are never printed; the npm job uses
`NODE_AUTH_TOKEN` and `--provenance`.

## 11. Manual recovery

Conflict reported:

```bash
git remote add upstream https://github.com/mesamirh/MovieBox-Tui.git
git fetch upstream
git checkout -b sync/manual-$(date +%Y-%m-%d) main
git merge upstream/main
# resolve by hand: keep MovieZen branding, the npm wrapper and the moviebox provider
bash .github/scripts/verify-branding.sh
node .github/scripts/validate-package-metadata.js
cargo test --locked
git push -u origin HEAD
```

Then open the pull request and set `upstream_commit` in
`.github/upstream-sync.json` to the upstream commit you merged, so the next run
starts from the right point.

Other situations:

| Situation | Action |
| :--- | :--- |
| Pull request closed without merging | Dispatch the workflow with `force: true`. |
| Branch contains foreign commits | Inspect `automation/upstream-sync`; the automation refuses to overwrite it. Recreate the branch or merge manually. |
| Sync ran but checks failed | The pull request is a draft. Fix on the branch (or upstream) and re-run the workflow; it updates the same pull request. |
| Release published with a bad artifact | Do not delete the tag; publish a patch release. Never force-push `main`. |
| npm publish failed after the GitHub release | Re-dispatch `release.yml` with `publish_release`; the npm job skips an already-published version. |

## 12. Limitations

- Conflict resolution is deliberately narrow: only `CHANGELOG.md` and `Cargo.lock`. Everything else needs a human, by design.
- The breaking-change list is heuristic (file paths, removed `MOVIEZEN_*` variables, removed `pub` items), not semantic analysis.
- `cargo test` and `cargo audit` need network access in Actions; a runner outage blocks the pull request rather than silently skipping checks.
- Upstream *releases* are not mirrored; only commits are synchronized. MovieZen versioning stays independent.
- The automation has not been run against the real repositories yet — see "Validation" in `docs/UPSTREAM_AUDIT.md`.
