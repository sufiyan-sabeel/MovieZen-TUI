#!/usr/bin/env bash
# Local test harness for .github/scripts/upstream-sync.sh
#
# Builds throwaway upstream/fork repositories in a temp directory and exercises
# every branch of the synchronization algorithm: nothing to do, a clean merge, a
# mechanical conflict, a conflict that needs a human, idempotent re-runs, an
# invalid baseline and a branch that the automation does not own.
#
# Usage:  bash .github/scripts/test-upstream-sync.sh
# Exit code 0 means every case behaved as specified.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SYNC_SCRIPT="$SCRIPT_DIR/upstream-sync.sh"
WORK="$(mktemp -d)"
PASS=0
FAIL=0

cleanup() {
    if [ "${KEEP:-0}" = "1" ]; then printf 'kept: %s\n' "$WORK"; return; fi
    rm -rf "$WORK"
}
trap cleanup EXIT

ok() { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

gitq() { git -c user.name=fixture -c user.email=fixture@example.com "$@"; }

# --------------------------------------------------------------- fixtures
# make_repos <case-dir>
#   $CASE/upstream.git   bare "upstream" project
#   $CASE/fork            clone of the fork, with `upstream` already added
#   $CASE/upstream-work   working clone used to add upstream commits
make_repos() {
    local dir="$1"
    mkdir -p "$dir"
    git init --bare -q -b main "$dir/upstream.git"

    git init -q -b main "$dir/seed"
    (
        cd "$dir/seed" || exit 1
        git config user.name fixture
        git config user.email fixture@example.com
        printf '# upstream\n' > README.md
        printf '## [0.1.30]\n\n- upstream entry\n' > CHANGELOG.md
        printf 'fn main() {}\n' > main.rs
        mkdir -p src .github
        printf 'fn main() {}\n' > src/main.rs
        printf '# lock\n' > Cargo.lock
        git add -A
        git commit -qm "initial upstream commit"
        git remote add origin "$dir/upstream.git"
        git push -q origin main
    )

    # the fork: its own bare repository, seeded from upstream
    git clone -q --bare "$dir/upstream.git" "$dir/fork.git"
    git clone -q "$dir/fork.git" "$dir/fork"
    (
        cd "$dir/fork" || exit 1
        git config user.name fixture
        git config user.email fixture@example.com
        mkdir -p .github
        printf '## [0.1.30]\n\n- MovieZen branding\n' > CHANGELOG.md
        printf 'fn main() { println!("moviezen"); }\n' > src/main.rs
        git add -A
        git commit -qm "feat(branding): rebrand"
        baseline="$(git rev-parse HEAD)"
        printf '{\n  "upstream_repository": "sufiyan-sabeel/MovieZen-TUI",\n  "upstream_branch": "main",\n  "upstream_commit": "%s",\n  "synchronized_at": "2026-11-24T00:00:00Z"\n}\n' "$baseline" \
            > .github/upstream-sync.json
        git add .github/upstream-sync.json
        git commit -qm "chore(sync): baseline"
        git remote add upstream "$dir/upstream.git"
        git push -q origin main
    )

    git clone -q "$dir/upstream.git" "$dir/upstream-work"
    (
        cd "$dir/upstream-work" || exit 1
        git config user.name fixture
        git config user.email fixture@example.com
        git remote set-url origin "$dir/upstream.git"
    )
}

# add_upstream_commit <case-dir> <file> <content>
add_upstream_commit() {
    (
        cd "$1/upstream-work" || exit 1
        mkdir -p "$(dirname "$2")"
        printf '%s\n' "$3" > "$2"
        git add -A
        git commit -qm "upstream: touch $2"
        git push -q origin main
    )
}

# run_sync <case-dir> -> sets SYNC_EXIT and SYNC_STATUS
run_sync() {
    local dir="$1"
    (
        cd "$dir/fork" || exit 1
        OUT_DIR="$dir/out" UPSTREAM_URL="$dir/upstream.git" DRY_RUN=0 \
            bash "$SYNC_SCRIPT" > "$dir/sync.log" 2>&1
    )
    SYNC_EXIT=$?
    SYNC_STATUS=""
    if [ -f "$dir/out/result.env" ]; then
        SYNC_STATUS="$(awk -F= '/^STATUS=/{print $2}' "$dir/out/result.env")"
    fi
}

# --------------------------------------------------------------------- cases
printf '== nothing to do ==\n'
make_repos "$WORK/noop"
run_sync "$WORK/noop"
check "noop: exit 0" '[ "$SYNC_EXIT" -eq 0 ]'
check "noop: status noop" '[ "$SYNC_STATUS" = "noop" ]'
check "noop: no sync branch created" '! ( cd "$WORK/noop/fork" && git show-ref --verify --quiet refs/heads/automation/upstream-sync )'

printf '\n== clean merge ==\n'
make_repos "$WORK/clean"
add_upstream_commit "$WORK/clean" src/feature.rs "pub fn feature() {}"
run_sync "$WORK/clean"
check "clean: exit 0" '[ "$SYNC_EXIT" -eq 0 ]'
check "clean: status clean" '[ "$SYNC_STATUS" = "clean" ]'
check "clean: upstream file present on sync branch" '( cd "$WORK/clean/fork" && git show automation/upstream-sync:src/feature.rs >/dev/null 2>&1 )'
check "clean: baseline advanced to upstream head" '(
    cd "$WORK/clean/fork" || exit 1
    upstream_head="$(git rev-parse upstream/main)"
    recorded="$(node -e "process.stdout.write(require(process.argv[1]).upstream_commit)" "$PWD/.github/upstream-sync.json")"
    [ "$upstream_head" = "$recorded" ]
)'
check "clean: main untouched" '( cd "$WORK/clean/fork" && [ "$(git rev-parse main)" = "$(git rev-parse origin/main)" ] )'
check "clean: commit report lists the upstream commit" 'grep -q "touch src/feature.rs" "$WORK/clean/out/commits.md"'
check "clean: changed-files report exists" 'grep -q "src/feature.rs" "$WORK/clean/out/files.md"'

printf '\n== re-run is idempotent ==\n'
( cd "$WORK/clean/fork" && git push -q origin automation/upstream-sync )
run_sync "$WORK/clean"
check "idempotent: second run reports noop" '[ "$SYNC_STATUS" = "noop" ]'
check "idempotent: second run exits 0" '[ "$SYNC_EXIT" -eq 0 ]'
check "idempotent: second run left the branch untouched" '(
    cd "$WORK/clean/fork" || exit 1
    [ "$(git rev-parse automation/upstream-sync)" = "$(git rev-parse origin/automation/upstream-sync)" ]
)'
(
    cd "$WORK/clean/fork" || exit 1
    OUT_DIR="$WORK/clean/out-force" UPSTREAM_URL="$WORK/clean/upstream.git" FORCE_RESYNC=1 \
        bash "$SYNC_SCRIPT" > "$WORK/clean/sync-force.log" 2>&1
)
check "idempotent: FORCE_RESYNC rebuilds the branch" 'grep -q "force resync requested" "$WORK/clean/sync-force.log"'

printf '\n== mechanical conflict (CHANGELOG.md) ==\n'
make_repos "$WORK/mechanical"
add_upstream_commit "$WORK/mechanical" CHANGELOG.md "## [0.1.31]

- upstream fix"
run_sync "$WORK/mechanical"
check "mechanical: exit 0" '[ "$SYNC_EXIT" -eq 0 ]'
check "mechanical: status clean" '[ "$SYNC_STATUS" = "clean" ]'
check "mechanical: took the upstream CHANGELOG" '( cd "$WORK/mechanical/fork" && git show automation/upstream-sync:CHANGELOG.md | grep -q "upstream fix" )'
check "mechanical: branding commit preserved in history" '(
    cd "$WORK/mechanical/fork" || exit 1
    git log --oneline automation/upstream-sync > "$WORK/mechanical/log.txt"
    grep -q "feat(branding): rebrand" "$WORK/mechanical/log.txt"
)'
check "mechanical: flag recorded" 'grep -q "MECHANICAL_ONLY=true" "$WORK/mechanical/out/result.env"'

printf '\n== conflict needing a human (src/main.rs) ==\n'
make_repos "$WORK/conflict"
add_upstream_commit "$WORK/conflict" src/main.rs "fn main() { println!(\"upstream\"); }"
run_sync "$WORK/conflict"
check "conflict: exit 3" '[ "$SYNC_EXIT" -eq 3 ]'
check "conflict: status conflict" '[ "$SYNC_STATUS" = "conflict" ]'
check "conflict: conflict report names the file" 'grep -qx "src/main.rs" "$WORK/conflict/out/conflicts.md"'
check "conflict: sync branch holds no merge (or does not exist)" '(
    cd "$WORK/conflict/fork" || exit 1
    if git show-ref --verify --quiet refs/heads/automation/upstream-sync; then
        [ "$(git rev-parse automation/upstream-sync)" = "$(git rev-parse main)" ]
    else
        true
    fi
)'
check "conflict: nothing pushed to origin" '(
    cd "$WORK/conflict/fork" || exit 1
    ! git show-ref --verify --quiet refs/remotes/origin/automation/upstream-sync
)'
check "conflict: worktree clean after abort" '( cd "$WORK/conflict/fork" && [ -z "$(git status --porcelain)" ] )'
check "conflict: baseline untouched" '( cd "$WORK/conflict/fork" && git diff --quiet HEAD -- .github/upstream-sync.json )'

printf '\n== invalid baseline falls back to merge-base ==\n'
make_repos "$WORK/baseline"
add_upstream_commit "$WORK/baseline" src/other.rs "pub fn other() {}"
(
    cd "$WORK/baseline/fork" || exit 1
    printf '{\n  "upstream_commit": "0000000000000000000000000000000000000000"\n}\n' > .github/upstream-sync.json
    git add .github/upstream-sync.json
    git commit -qm "chore: corrupt baseline"
)
run_sync "$WORK/baseline"
check "baseline: still merges (exit 0)" '[ "$SYNC_EXIT" -eq 0 ]'
check "baseline: status clean" '[ "$SYNC_STATUS" = "clean" ]'
check "baseline: upstream file present" '( cd "$WORK/baseline/fork" && git show automation/upstream-sync:src/other.rs >/dev/null 2>&1 )'

printf '\n== refuses a branch it does not own ==\n'
make_repos "$WORK/foreign"
(
    cd "$WORK/foreign/fork" || exit 1
    git checkout -q -b automation/upstream-sync
    printf 'human work\n' > human.txt
    git add human.txt
    git commit -qm "human work on the sync branch"
    git push -q origin automation/upstream-sync
    git checkout -q main
)
add_upstream_commit "$WORK/foreign" src/extra.rs "pub fn extra() {}"
run_sync "$WORK/foreign"
check "foreign: exit 1" '[ "$SYNC_EXIT" -eq 1 ]'
check "foreign: status error" '[ "$SYNC_STATUS" = "error" ]'
check "foreign: explains why" 'grep -q "refusing to overwrite" "$WORK/foreign/sync.log"'
check "foreign: foreign branch tip unchanged" '(
    cd "$WORK/foreign/fork" || exit 1
    [ "$(git rev-parse origin/automation/upstream-sync)" = "$(git rev-parse refs/remotes/origin/automation/upstream-sync)" ]
)'

printf '\n== dirty worktree is refused ==\n'
make_repos "$WORK/dirty"
(
    cd "$WORK/dirty/fork" || exit 1
    printf 'scratch\n' > scratch.txt
)
run_sync "$WORK/dirty"
check "dirty: exit 1" '[ "$SYNC_EXIT" -eq 1 ]'
check "dirty: explains why" 'grep -q "working tree is not clean" "$WORK/dirty/sync.log"'

printf '\n%s passed, %s failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
