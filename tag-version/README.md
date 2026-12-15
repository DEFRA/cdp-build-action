# Tag Version

Works out the next version of a repository from its git tags and commit messages, and tags the commit with it.

It is a copy of [anothrNick/github-tag-action](https://github.com/anothrNick/github-tag-action) 1.75.0 (MIT, see
`LICENSE`), run as a composite action. It runs on the runner and downloads nothing, unlike the original Docker action,
which installed its base image, Alpine packages and the `semver` npm package on every run.

## How the version is bumped

- The latest semver tag is found (or `0.0.0` when there is none).
- Commit messages since that tag are searched for `#major`, `#minor`, `#patch` or `#none`.
- Without one of those, `default-bump` is used (`minor`).
- With `prerelease: true`, outside `main` and `master`, the version gets a suffix: `1.3.0-beta.0`, then `1.3.0-beta.1`.
- The pre-release number is one more than the highest `<version>-<suffix>.N` tag anywhere in the repository. The
  original only counted tags in the branch history, so a rebased or amended branch picked a number that was already
  taken. A commit that already has a pre-release tag keeps it, also with `tag-context: repo`, where the original gave
  it a new number. These are the only changes from the original.

## Example usage

```yaml
- name: Work out the next version
  id: version
  uses: DEFRA/cdp-build-action/tag-version@main
  with:
    github-token: ${{ secrets.GITHUB_TOKEN }}
    dry-run: true

- name: Tag the release
  uses: DEFRA/cdp-build-action/tag-version@main
  with:
    github-token: ${{ secrets.GITHUB_TOKEN }}
```

The repository must be checked out with its tags (`fetch-depth: 0`). The runner needs `git`, `curl` and `jq`, which
GitHub-hosted runners have.

## Inputs

| Input | Default | Description |
| --- | --- | --- |
| `github-token` | | Token used to create the tag |
| `dry-run` | `false` | Only work out the next version |
| `default-bump` | `minor` | `major`, `minor`, `patch` or `none` |
| `with-v` | `false` | Prefix the version with `v` |
| `tag-prefix` | | Custom prefix, overrides `with-v` |
| `tag-context` | `repo` | `repo`: latest tag in the repository. `branch`: latest tag merged into `HEAD` |
| `prerelease` | `false` | Create a prerelease version outside `main` and `master` |
| `prerelease-suffix` | `beta` | Prerelease identifier |

An input left empty falls back to the environment variable the original action read (`GITHUB_TOKEN`, `DRY_RUN`, `DEFAULT_BUMP`,
`WITH_V`, `TAG_PREFIX`, `TAG_CONTEXT`, `PRERELEASE`, `PRERELEASE_SUFFIX`), then to the default above. The original's
other variables, such as `CUSTOM_TAG`, still work when set in the job environment, e.g. through `$GITHUB_ENV`.

## Outputs

`new_tag` (the new version), `tag` (the latest version after the run), `old_tag` (the previous version) and `part`
(what was bumped).

## Tests

```sh
tag-version/test/bump-version.test.sh   # needs only bash
tag-version/test/tag.test.sh            # needs git
```

`bump-version.test.sh` checks `bump_version` against `test/bump-expected.txt`: npm `semver` 7.8.6's answer for every
combination of part (`major`, `minor`, `patch`, `prerelease`), version (`test/versions.txt`) and prerelease id
(`test/preids.txt`). After adding a line to either list, regenerate the file (needs `npm` and `node`); the test fails
until you do:

```sh
tag-version/test/generate-bump-expected.sh
```

Where npm can't produce a version, our function fails with an error (the npm CLI prints `null` for an invalid prerelease
id).

`tag.test.sh` runs `tag.sh` in dry-run mode on throwaway git repos and checks the version it works out. The expected
versions are the ones the original action produced, except the pre-release numbering after rewritten history. Set `TAG_SCRIPT` to run the same scenarios against another script.
