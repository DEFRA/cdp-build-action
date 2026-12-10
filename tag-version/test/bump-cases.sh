#!/bin/bash

# Prints part|version|preid for every part, version in versions.txt and prerelease id in preids.txt.
bump_cases() {
    local test_dir version part preid
    test_dir="$(dirname "${BASH_SOURCE[0]}")"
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
        done < <(command grep -v -e '^#' -e '^$' "${test_dir}/preids.txt")
    done < <(command grep -v -e '^#' -e '^$' "${test_dir}/versions.txt")
}
