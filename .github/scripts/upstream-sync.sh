#!/usr/bin/env bash
# MovieZen-TUI upstream synchronization — core logic.
#
# This script is the whole synchronization algorithm. The workflow that calls it
# (`.github/workflows/upstream-sync.yml`) only handles triggers, pushing and the
# pull request, so the behaviour below can be tested locally without GitHub
# Actions: see `.github/scripts/test-upstream-sync.sh`.
#
# It never pushes, never deletes a branch, never force-pushes over work it did
# not create, and never touches the upstream repository.
#
# Environment (all optional, defaults in brackets):
#   UPSTREAM_REMOTE      git remote name for upstream           [upstream]
#   UPSTREAM_URL         upstream clone URL     [https://github.com/sufiyan-sabeel/MovieZen-TUI.git]
#   UPSTREAM_REF         branch/tag to sync     [upstream default branch]
#   TARGET_BRANCH        branch to merge into   [main]
#   SYNC_BRANCH          synchronization branch [automation/upstream-sync]
#   BASELINE_FILE        last synced upstream commit            [.github/upstream-sync.json]
#   MECHANICAL_FILES     conflicts resolved automatically       [CHANGELOG.md Cargo.lock]
#   OUT_DIR              report directory                       [/tmp/upstream-sync]
#   DRY_RUN              1 = do everything except commit         [0]
#   FORCE_RESYNC         1 = ignore the recorded baseline and re-sync from the
#                             merge base (escape hatch for a closed PR)   [0]
#
# Exit codes: 0 = clean merge or nothing to do, 3 = conflict for a human, 1 = error.
# Machine-readable outcome: $OUT_DIR/result.env (STATUS, RANGE, HEAD, BRANCH, ...).

set -uo pipefail

UPSTREAM_REMOTE="${UPSTREAM_REMOTE:-upstream}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/sufiyan-sabeel/MovieZen-TUI.git}"
UPSTREAM_REF="${UPSTREAM_REF:-}"
TARGET_BRANCH="${TARGET_BRANCH:-main}"
SYNC_BRANCH="${SYNC_BRANCH:-automation/upstream-sync}"
BASELINE_FILE="${BASELINE_FILE:-.github/upstream-sync.json}"
MECHANICAL_FILES="${MECHANICAL_FILES:-CHANGELOG.md Cargo.lock}"
OUT_DIR="${OUT_DIR:-/tmp/upstream-sync}"
DRY_RUN="${DRY_RUN:-0}"

BOT_NAME="moviezen-upstream-sync[bot]"
BOT_EMAIL="moviezen-upstream-sync@users.noreply.github.com"

log() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; finish error; exit 1; }

finish() {
    local status="$1"
    {
        printf 'STATUS=%s\n' "$status"
        printf 'RANGE=%s\n' "${RANGE:-}"
        printf 'UPSTREAM_BRANCH=%s\n' "${UPSTREAM_BRANCH:-}"
        printf 'UPSTREAM_HEAD=%s\n' "${UPSTREAM_HEAD:-}"
        printf 'BASELINE=%s\n' "${BASELINE:-}"
        printf 'COMMIT_COUNT=%s\n' "${COMMIT_COUNT:-0}"
        printf 'SYNC_BRANCH=%s\n' "$SYNC_BRANCH"
        printf 'MERGE_SHA=%s\n' "$(git rev-parse HEAD 2>/dev/null || true)"
        printf 'MECHANICAL_ONLY=%s\n' "${MECHANICAL_ONLY:-false}"
    } > "$OUT_DIR/result.env"
    {
        printf '### Upstream synchronization: %s\n\n' "$status"
        printf '| Field | Value |\n| :--- | :--- |\n'
        printf '| Status | `%s` |\n' "$status"
        printf '| Upstream branch | `%s` |\n' "${UPSTREAM_BRANCH:-}"
        printf '| Upstream head | `%s` |\n' "${UPSTREAM_HEAD:-}"
        printf '| Baseline | `%s` |\n' "${BASELINE:-}"
        printf '| New commits | %s |\n' "${COMMIT_COUNT:-0}"
        printf '| Sync branch | `%s` |\n' "$SYNC_BRANCH"
    } > "$OUT_DIR/summary.md"
}

mkdir -p "$OUT_DIR"
: > "$OUT_DIR/commits.md"
: > "$OUT_DIR/files.md"
: > "$OUT_DIR/conflicts.md"
: > "$OUT_DIR/breaking.md"

# ---------------------------------------------------------------- preconditions
[ -d .git ] || die "not inside a git repository"
[ -z "$(git status --porcelain)" ] || die "working tree is not clean; refusing to synchronize"

git config user.name "$BOT_NAME"
git config user.email "$BOT_EMAIL"

# The workflow checks out a single ref; make sure the target branch exists locally.
if ! git show-ref --verify --quiet "refs/heads/$TARGET_BRANCH" \
    && git show-ref --verify --quiet "refs/remotes/origin/$TARGET_BRANCH"; then
    git branch "$TARGET_BRANCH" "origin/$TARGET_BRANCH" >/dev/null 2>&1 || true
fi

ORIGINAL_REF="$(git symbolic-ref --quiet --short HEAD || git rev-parse HEAD)"

# ------------------------------------------------------------- upstream remote
if git remote get-url "$UPSTREAM_REMOTE" >/dev/null 2>&1; then
    CURRENT_URL="$(git remote get-url "$UPSTREAM_REMOTE")"
    if [ "$CURRENT_URL" != "$UPSTREAM_URL" ]; then
        git remote set-url "$UPSTREAM_REMOTE" "$UPSTREAM_URL"
    fi
else
    git remote add "$UPSTREAM_REMOTE" "$UPSTREAM_URL"
fi

git fetch --tags --prune "$UPSTREAM_REMOTE" >/dev/null 2>&1 || die "unable to fetch from $UPSTREAM_URL"

UPSTREAM_BRANCH="$UPSTREAM_REF"
if [ -z "$UPSTREAM_BRANCH" ]; then
    UPSTREAM_BRANCH="$(git ls-remote --symref "$UPSTREAM_REMOTE" HEAD 2>/dev/null \
        | awk '/^ref:/ {sub("refs/heads/", "", $2); print $2; exit}')"
fi
[ -n "$UPSTREAM_BRANCH" ] || die "unable to resolve the upstream default branch"

git fetch "$UPSTREAM_REMOTE" "$UPSTREAM_BRANCH" >/dev/null 2>&1 \
    || die "unable to fetch $UPSTREAM_REMOTE/$UPSTREAM_BRANCH"

UPSTREAM_HEAD="$(git rev-parse "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH")"
log "upstream/$UPSTREAM_BRANCH = $UPSTREAM_HEAD"

# --------------------------------------------------------------------- baseline
BASELINE=""
if [ -f "$BASELINE_FILE" ]; then
    BASELINE="$(node -e '
        try {
            const state = require(process.argv[1]);
            process.stdout.write(state.upstream_commit || "");
        } catch { process.stdout.write(""); }
    ' "$PWD/$BASELINE_FILE" 2>/dev/null || true)"
fi
if [ -n "$BASELINE" ] && ! git cat-file -e "$BASELINE^{commit}" 2>/dev/null; then
    log "baseline $BASELINE is not in this repository; falling back to merge-base"
    BASELINE=""
fi
if [ -z "$BASELINE" ]; then
    BASELINE="$(git merge-base "$TARGET_BRANCH" "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH" 2>/dev/null || true)"
fi
if [ "${FORCE_RESYNC:-0}" = "1" ]; then
    log "force resync requested: ignoring the recorded baseline"
    BASELINE="$(git merge-base "$TARGET_BRANCH" "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH" 2>/dev/null || true)"
fi
log "baseline = ${BASELINE:-none}"

# ------------------------------------------------------------------- new work?
if git merge-base --is-ancestor "$UPSTREAM_HEAD" "$TARGET_BRANCH" 2>/dev/null; then
    log "upstream is already fully merged into $TARGET_BRANCH; nothing to do"
    RANGE=""
    COMMIT_COUNT=0
    finish noop
    exit 0
fi

RANGE="${UPSTREAM_HEAD}"
[ -n "$BASELINE" ] && RANGE="$BASELINE..$UPSTREAM_HEAD"
COMMIT_COUNT="$(git rev-list --count "$RANGE" 2>/dev/null || echo 0)"
log "$COMMIT_COUNT new upstream commit(s) in $RANGE"

if [ "$COMMIT_COUNT" -eq 0 ] 2>/dev/null; then
    log "nothing new since the recorded baseline; use FORCE_RESYNC=1 to rebuild the branch anyway"
    finish noop
    exit 0
fi

git log --no-merges --pretty=format:'- [`%h`](https://github.com/sufiyan-sabeel/MovieZen-TUI/commit/%H) %s (%an)' \
    "$RANGE" > "$OUT_DIR/commits.md" 2>/dev/null || true
printf '\n' >> "$OUT_DIR/commits.md"

# ------------------------------------------------------ existing sync branch?
if git show-ref --verify --quiet "refs/remotes/origin/$SYNC_BRANCH"; then
    TIP_AUTHOR="$(git log -1 --pretty=%an "refs/remotes/origin/$SYNC_BRANCH" 2>/dev/null || true)"
    TIP_SUBJECT="$(git log -1 --pretty=%s "refs/remotes/origin/$SYNC_BRANCH" 2>/dev/null || true)"
    case "$TIP_AUTHOR" in
        "$BOT_NAME"|"github-actions[bot]") ;;
        *)
            case "$TIP_SUBJECT" in
                chore\(sync\)*|Merge\ upstream*) ;;
                *) die "origin/$SYNC_BRANCH has commits that this automation did not create (author: $TIP_AUTHOR); refusing to overwrite it" ;;
            esac
            ;;
    esac
    log "origin/$SYNC_BRANCH is automation-owned; it will be updated in place"
fi

# -------------------------------------------------------------- do the merge
git checkout -B "$SYNC_BRANCH" "$TARGET_BRANCH" >/dev/null 2>&1 \
    || die "unable to create $SYNC_BRANCH from $TARGET_BRANCH"

MECHANICAL_ONLY=false
if git merge --no-ff --no-edit "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH" >/dev/null 2>&1; then
    log "merged cleanly"
else
    log "merge produced conflicts"
    git diff --name-only --diff-filter=U > "$OUT_DIR/conflicts.md" 2>/dev/null || true
    MECHANICAL_ONLY=true
    while IFS= read -r file; do
        [ -z "$file" ] && continue
        case " $MECHANICAL_FILES " in
            *" $file "*)
                git checkout --theirs -- "$file" >/dev/null 2>&1
                git add -- "$file"
                log "auto-resolved from upstream: $file"
                ;;
        esac
    done < "$OUT_DIR/conflicts.md"

    if [ -n "$(git diff --name-only --diff-filter=U)" ]; then
        git diff --name-only --diff-filter=U > "$OUT_DIR/conflicts.md"
        log "conflicts require a human:"
        sed 's/^/  - /' "$OUT_DIR/conflicts.md" >&2
        git merge --abort >/dev/null 2>&1 || true
        git checkout "$ORIGINAL_REF" >/dev/null 2>&1 || true
        finish conflict
        exit 3
    fi
    git commit --no-edit --quiet || die "unable to commit the resolved merge"
    log "conflicts were mechanical only; merge committed"
fi

# ------------------------------------------------------------- merge report
git diff --stat "HEAD^1" HEAD > "$OUT_DIR/files.md" 2>/dev/null || true
printf '\n### Changed files\n\n```\n' >> "$OUT_DIR/files.md"
git diff --name-status "HEAD^1" HEAD >> "$OUT_DIR/files.md" 2>/dev/null || true
printf '```\n' >> "$OUT_DIR/files.md"

# --------------------------------------------------- potential breaking changes
{
    PUBLIC_FILES="Cargo.toml npm/package.json src/config.rs src/models.rs src/providers/models.rs install.sh install.ps1"
    for file in $PUBLIC_FILES; do
        if git diff --name-only "HEAD^1" HEAD | grep -qx "$file"; then
            printf -- '- `%s` changed upstream: review public behaviour, configuration keys and packaging.\n' "$file"
        fi
    done
    if git diff "HEAD^1" HEAD -- . | grep -qE '^-[^-].*MOVIEZEN_[A-Z_]+'; then
        printf -- '- An environment variable was removed or renamed upstream: check the `MOVIEZEN_*` surface.\n'
    fi
    if git diff "HEAD^1" HEAD -- src | grep -qE '^-pub (fn|struct|enum|const|trait)'; then
        printf -- '- A public library item was removed or renamed: check integration tests and the npm wrapper.\n'
    fi
} > "$OUT_DIR/breaking.md"
[ -s "$OUT_DIR/breaking.md" ] || printf 'No public-surface changes detected by the heuristics.\n' > "$OUT_DIR/breaking.md"

# ------------------------------------------------------------------- baseline
if [ "$DRY_RUN" = "1" ]; then
    log "dry run: not recording the new baseline"
else
    mkdir -p "$(dirname "$BASELINE_FILE")"
    cat > "$BASELINE_FILE" <<EOF
{
  "upstream_repository": "sufiyan-sabeel/MovieZen-TUI",
  "upstream_branch": "$UPSTREAM_BRANCH",
  "upstream_commit": "$UPSTREAM_HEAD",
  "synchronized_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
    git add "$BASELINE_FILE"
    if ! git diff --cached --quiet; then
        git commit --quiet -m "chore(sync): record upstream $UPSTREAM_HEAD"
    fi
fi

log "synchronization branch $SYNC_BRANCH is ready at $(git rev-parse --short HEAD)"
finish clean
exit 0
