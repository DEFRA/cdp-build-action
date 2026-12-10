#!/bin/bash
# Checks bump_version against npm semver's answers recorded in bump-expected.txt.

set -uo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION_DIR="$(dirname "$TEST_DIR")"
EXPECTED="${TEST_DIR}/bump-expected.txt"
source "${TEST_DIR}/assert.sh"
source "${TEST_DIR}/bump-cases.sh"
source "${ACTION_DIR}/bump-version.sh"

recorded_cases() {
    command grep -v '^#' "$EXPECTED" | cut -d'|' -f1-3
}

if [ "$(bump_cases)" != "$(recorded_cases)" ]
then
    echo "FAIL bump-expected.txt is out of date with versions.txt or preids.txt, run generate-bump-expected.sh"
    exit 1
fi

while IFS='|' read -r part version preid expected
do
    actual=$(bump_version "$part" "$version" "$preid" 2>/dev/null || echo "error")
    check "bump_version ${part} '${version}' ${preid}" "$expected" "$actual"
done < <(command grep -v '^#' "$EXPECTED")

check "bump_version rejects an unknown part" error "$(bump_version unknown 1.2.3 2>/dev/null || echo "error")"

report
