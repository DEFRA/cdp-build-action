# CDP revoke-github-token Action

The `revoke-github-token` action revokes a GitHub App installation token and should be called at the end of every
workflow job that obtains a scoped, short-lived GitHub App installation token from [get-github-token-v2](../get-github-token-v2).

The [get-github-token-v2](../get-github-token-v2) creates a token which is valid for 60 minutes, but most workflow jobs complete
well within this timeframe. To prevent the token being reused elsewhere by a bad actor we should revoke the token.

## Prerequisites

A short-lived GitHub access token.

## Inputs

None - this workflow assumes that the GitHub CLI (`gh`) has been configured with a short-lived access token which is eligible for being revoked.

## How to use it

### Standard CI/CD workflow (single repo)

Most workflows only need a token for their own repository to commit/push and bypass branch protection.
Omit `repositories` and it defaults to the calling repo:

```yaml
      - name: Check out code
        uses: actions/checkout@v4

      - name: Get token
        id: get-token
        uses: DEFRA/cdp-build-action/revoke-github-token@stable
        with:
          token: 
```
