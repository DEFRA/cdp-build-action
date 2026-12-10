#!/bin/bash

# Same results as the npm semver CLI (`semver -i <part> [--preid <id>] <version>`) for the tags tag.sh matches (no build metadata).
bump_version() {
    local part=$1 version=$2 preid=${3:-}
    local number='0|[1-9][0-9]*'
    local identifier="[0-9]*[A-Za-z-][0-9A-Za-z-]*|${number}"

    if [[ ! "$version" =~ ^v?(${number})\.(${number})\.(${number})(-((${identifier})(\.(${identifier}))*))?$ ]]
    then
        echo "::error::Not a semver version: ${version}" >&2
        return 1
    fi

    local major=${BASH_REMATCH[1]} minor=${BASH_REMATCH[2]} patch=${BASH_REMATCH[3]}
    local pre=()
    if [ -n "${BASH_REMATCH[5]}" ]
    then
        IFS='.' read -ra pre <<< "${BASH_REMATCH[5]}"
    fi

    case "$part" in
        major)
            if [ "$minor" != 0 ] || [ "$patch" != 0 ] || [ ${#pre[@]} -eq 0 ]
            then
                major=$((major + 1))
            fi
            echo "${major}.0.0";;
        minor)
            if [ "$patch" != 0 ] || [ ${#pre[@]} -eq 0 ]
            then
                minor=$((minor + 1))
            fi
            echo "${major}.${minor}.0";;
        patch)
            if [ ${#pre[@]} -eq 0 ]
            then
                patch=$((patch + 1))
            fi
            echo "${major}.${minor}.${patch}";;
        prerelease)
            if [ ${#pre[@]} -eq 0 ]
            then
                patch=$((patch + 1))
                pre=(0)
            else
                local i incremented=false
                for ((i = ${#pre[@]} - 1; i >= 0; i--))
                do
                    if [[ "${pre[i]}" =~ ^[0-9]+$ ]]
                    then
                        pre[i]=$((pre[i] + 1))
                        incremented=true
                        break
                    fi
                done
                if ! $incremented
                then
                    pre+=(0)
                fi
            fi
            if [ -n "$preid" ]
            then
                if [[ ! "$preid" =~ ^(${identifier})(\.(${identifier}))*$ ]]
                then
                    echo "::error::Not a valid prerelease identifier: ${preid}" >&2
                    return 1
                fi
                local preid_parts
                IFS='.' read -ra preid_parts <<< "$preid"
                local IFS='.'
                if [[ "${pre[*]:0:${#preid_parts[@]}}" != "${preid_parts[*]}" || ! "${pre[${#preid_parts[@]}]:-}" =~ ^[0-9]+$ ]]
                then
                    pre=("$preid" 0)
                fi
            fi
            local IFS='.'
            echo "${major}.${minor}.${patch}-${pre[*]}";;
        *)
            echo "::error::Unknown version part: ${part}" >&2
            return 1;;
    esac
}
