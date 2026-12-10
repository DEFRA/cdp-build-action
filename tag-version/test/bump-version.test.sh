#!/bin/bash
# Compares bump_version with npm semver on every part, version (versions.txt) and prerelease id (preids.txt).

set -uo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION_DIR="$(dirname "$TEST_DIR")"
SEMVER_VERSION=${SEMVER_VERSION:-7.8.6}
source "${TEST_DIR}/assert.sh"
source "${ACTION_DIR}/bump-version.sh"

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT

npm install --silent --no-save --prefix "${workdir}/semver" "semver@${SEMVER_VERSION}" > /dev/null || exit 1

data_lines() {
    command grep -v -e '^#' -e '^$' "${TEST_DIR}/$1"
}

cases="${workdir}/cases.txt"
while read -r version
do
    [ "$version" == "-" ] && version=""
    for part in major minor patch prerelease
    do
        printf '%s|%s|\n' "$part" "$version"
    done
    while read -r preid
    do
        printf 'prerelease|%s|%s\n' "$version" "$preid"
    done < <(data_lines preids.txt)
done < <(data_lines versions.txt) > "$cases"

expected="${workdir}/expected.txt"
node -e '
const semver = require(process.argv[1])
for (const line of require("fs").readFileSync(0, "utf8").split("\n").filter(Boolean)) {
    const [part, version, preid] = line.split("|")
    console.log(semver.inc(version, part, preid || undefined) ?? "error")
}' "${workdir}/semver/node_modules/semver" < "$cases" > "$expected"

while IFS='|' read -r part version preid <&3 && read -r expected_version <&4
do
    actual=$(bump_version "$part" "$version" "$preid" 2>/dev/null || echo "error")
    check "bump_version ${part} '${version}' ${preid}" "$expected_version" "$actual"
done 3< "$cases" 4< "$expected"

check "bump_version rejects an unknown part" error "$(bump_version unknown 1.2.3 2>/dev/null || echo "error")"

report
