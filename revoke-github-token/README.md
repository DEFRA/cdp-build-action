# CDP revoke-github-token Action

The `revoke-github-token` action revokes a GitHub App installation token and should be called at the end of every
workflow job that obtains a scoped, short-lived GitHub App installation token from [get-github-token-v2](../get-github-token-v2).

The [get-github-token-v2](../get-github-token-v2) creates a token which is valid for 60 minutes, but most workflow jobs complete
well within this timeframe. To prevent the token being reused elsewhere by a bad actor we should revoke the token.

## Prerequisites

gh CLI configured with a short-lived GitHub access token.

## Inputs

None - this workflow assumes that the GitHub CLI (`gh`) has been configured with a short-lived access token which is eligible for being revoked.

## How to use it

Most workflows only need a token for their own repository to commit/push and bypass branch protection.
Omit `repositories` and it defaults to the calling repo:

```yaml
      - name: Check out code
        uses: actions/checkout@v4

      - name: Get token
        id: get-token
        uses: DEFRA/cdp-build-action/get-github-token-v2@stable
        with:
          role_to_assume: arn:aws:iam::094954420758:role/github-actions-role
          token_service_url: https://dn6yr97qx9.execute-api.eu-west-2.amazonaws.com/management/github/token
          email: ${{ env.cdp-gitbot-email }}
          username: ${{ env.cdp-gitbot-name }}

      - name: Revoke token
        uses: DEFRA/cdp-build-action/revoke-github-token@stable
```
