#!/bin/bash
# Runs tag.sh on throwaway git repos. Expected versions were recorded from anothrNick/github-tag-action 1.75.0,
# except pre-release numbering after rewritten history, which we changed (see README).

set -uo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION_DIR="$(dirname "$TEST_DIR")"
TAG_SCRIPT=${TAG_SCRIPT:-"${ACTION_DIR}/tag.sh"}
source "${TEST_DIR}/assert.sh"

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT

new_repo() {
    rm -rf "${workdir}/origin.git" "${workdir}/repo"
    git init -q --bare "${workdir}/origin.git"
    git init -q -b main "${workdir}/repo"
    git -C "${workdir}/repo" remote add origin "${workdir}/origin.git"
    commit "initial commit"
}

commit() {
    git -C "${workdir}/repo" -c user.name=test -c user.email=test@example.com commit -q --allow-empty -m "$1"
}

amend() {
    git -C "${workdir}/repo" -c user.name=test -c user.email=test@example.com commit -q --amend --allow-empty -m "$1"
}

tag() {
    git -C "${workdir}/repo" tag "$1"
    git -C "${workdir}/repo" push -q origin "$1"
}

branch() {
    git -C "${workdir}/repo" checkout -q -b "$1"
}

new_tag_from() {
    local output="${workdir}/output"
    : > "$output"
    (
        cd "${workdir}/repo" || exit 1
        env -i PATH="$PATH" HOME="$workdir" \
            GITHUB_WORKSPACE="${workdir}/repo" GITHUB_OUTPUT="$output" \
            WITH_V=false DRY_RUN=true "$@" \
            "$TAG_SCRIPT" > "${workdir}/log" 2>&1
    ) || { echo "tag.sh failed:"; cat "${workdir}/log"; }
    sed -n 's/^new_tag=//p' "$output" | tail -n 1
}

new_repo
check "no tags yet: minor from 0.0.0" 0.1.0 "$(new_tag_from)"

tag 1.2.3; commit "a change"
check "default bump is minor" 1.3.0 "$(new_tag_from)"
check "DEFAULT_BUMP=patch" 1.2.4 "$(new_tag_from DEFAULT_BUMP=patch)"

commit "breaking #major"
check "#major in a commit since the last tag" 2.0.0 "$(new_tag_from)"

new_repo; tag 1.2.3; commit "small fix #patch"
check "#patch in a commit since the last tag" 1.2.4 "$(new_tag_from)"

new_repo; tag 1.2.3
check "no commits since the last tag" 1.2.3 "$(new_tag_from)"

new_repo; tag 1.2.3; tag 1.10.0; commit "a change"
check "repo context picks the highest version" 1.11.0 "$(new_tag_from)"

new_repo; tag 1.2.3; commit "a change"
check "empty TAG_PREFIX is ignored" 1.3.0 "$(new_tag_from TAG_PREFIX=)"

new_repo; tag 1.2.3; branch feature/x; commit "a change"
check "prerelease on a branch" 1.3.0-beta.0 "$(new_tag_from TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=beta)"
tag 1.3.0-beta.0; commit "another change"
check "next prerelease on the same branch" 1.3.0-beta.1 "$(new_tag_from TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=beta)"

new_repo; tag 1.2.3; commit "a change"
check "no prerelease on main" 1.3.0 "$(new_tag_from TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=beta)"

new_repo; tag 1.2.3; branch hotfix/urgent_B; commit "hotfix"
hotfix="DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-urgent-b"
# shellcheck disable=SC2086
check "hotfix" 1.2.4-hotfix-urgent-b.0 "$(new_tag_from $hotfix)"
tag 1.2.4-hotfix-urgent-b.0; commit "another hotfix"
# shellcheck disable=SC2086
check "next hotfix" 1.2.4-hotfix-urgent-b.1 "$(new_tag_from $hotfix)"

new_repo; tag 1.2.3; branch hotfix/x; commit "hotfix"; tag 1.2.4-hotfix-x.0
amend "hotfix, reworded"
# shellcheck disable=SC2086
check "hotfix after the tagged commit was rewritten away" 1.2.4-hotfix-x.1 "$(new_tag_from DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-x)"
tag 1.2.4-hotfix-x.1
# shellcheck disable=SC2086
check "re-run on a commit that already has a hotfix tag" 1.2.4-hotfix-x.1 "$(new_tag_from DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-x)"
amend "hotfix, reworded again"; tag 1.2.4-hotfix-x.2
git -C "${workdir}/repo" checkout -q 1.2.4-hotfix-x.1
check "re-run on an older commit keeps its own hotfix tag" 1.2.4-hotfix-x.1 "$(new_tag_from DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-x)"

new_repo; tag 1.2.3; branch hotfix/x; commit "one"; tag 1.2.4-hotfix-x.0; commit "two"; tag 1.2.4-hotfix-x.1
git -C "${workdir}/repo" checkout -q 1.2.4-hotfix-x.0
check "forced re-run on an older commit takes the next free number" 1.2.4-hotfix-x.2 "$(new_tag_from DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-x FORCE_WITHOUT_CHANGES=true)"

new_repo; tag 1.2.3; branch hotfix/x; commit "one"; tag 1.2.4-hotfix-x.9; commit "two"; tag 1.2.4-hotfix-x.10; commit "three"
check "pre-release numbers compare as numbers" 1.2.4-hotfix-x.11 "$(new_tag_from DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-x)"

new_repo; tag 1.2.3-hotfix-x.5; tag 1.2.3; branch hotfix/x; commit "hotfix"
check "pre-release tags of another version are ignored" 1.2.4-hotfix-x.0 "$(new_tag_from DEFAULT_BUMP=patch TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=hotfix-x)"

new_repo; tag 1.2.3; tag v1.5.0; commit "a change"
check "v-prefixed tag is ignored without WITH_V" 1.3.0 "$(new_tag_from)"

new_repo; tag 1.2.3; tag api-docs-9.0.0; commit "a change"
check "tag ending in a version is ignored" 1.3.0 "$(new_tag_from)"
check "CUSTOM_TAG overrides the computed version" 1.2.4-hotfix "$(new_tag_from CUSTOM_TAG=1.2.4-hotfix)"

new_repo; tag v1.2.3; tag release-v9.0.0; commit "a change"
check "tag ending in a v-version is ignored with WITH_V" v1.3.0 "$(new_tag_from WITH_V=true)"

new_repo; tag 1.2.3; branch feature/x; tag api-docs-1.3.0-beta.4; commit "a change"
check "prerelease tag ending in a version is ignored" 1.3.0-beta.0 "$(new_tag_from TAG_CONTEXT=branch PRERELEASE=true PRERELEASE_SUFFIX=beta)"

report
