#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    printf 'Usage: %s /path/to/coffee-touring\n' "$0" >&2
    exit 2
fi

deploy_repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
game_repo=$(cd -- "$1" && pwd)
export_script="$game_repo/tools/export_web.sh"
if [[ ! -x "$export_script" ]] || [[ -n "$(git -C "$game_repo" status --porcelain)" ]]; then
    printf 'Use a clean game checkout with tools/export_web.sh: %s\n' "$game_repo" >&2
    exit 1
fi

branch=refs/heads/main
remote_ref=$(git -C "$deploy_repo" ls-remote --exit-code origin "$branch")
expected_commit=${remote_ref%%$'\t'*}
source_commit=$(git -C "$game_repo" rev-parse --short HEAD)
"$export_script" --threads
export_dir="$game_repo/build/web-threads"

scratch=$(mktemp -d "${TMPDIR:-/var/tmp}/coffee-touring-publish.XXXXXXXX")
trap 'rm -r -- "$scratch"' EXIT
stage="$scratch/site"
mkdir -- "$stage"
cp -- "$deploy_repo"/{README.md,render.yaml,publish.sh} "$stage/"
cp -- "$export_dir"/index.* "$stage/"
(
    cd -- "$stage"
    sha256sum index.* > SHA256SUMS
)

export GIT_INDEX_FILE="$scratch/index"
git -C "$deploy_repo" --work-tree="$stage" add --all
tree=$(git -C "$deploy_repo" write-tree)
commit=$(git -C "$deploy_repo" commit-tree "$tree" -m "Web build $source_commit (threaded, raw PCK)")
git -C "$deploy_repo" push --force-with-lease="$branch:$expected_commit" origin "$commit:$branch"

# The service's Git webhook does not fire for force-pushed single-build
# branches, so trigger the deploy explicitly when a Render key is available.
if [[ -n "${RENDER_API_KEY:-}" ]]; then
    service=${RENDER_SERVICE_ID:-srv-dcfege5g1s2s73abjhp0}
    curl -fsS -X POST -H "Authorization: Bearer $RENDER_API_KEY" \
        -H 'Content-Type: application/json' -d '{"clearCache":"clear"}' \
        "https://api.render.com/v1/services/$service/deploys" >/dev/null
    printf 'Triggered Render deploy for %s\n' "$service"
fi
