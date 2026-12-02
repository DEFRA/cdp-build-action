# CDP setup-github Action

The `setup-github` action configures git with a `user.name` and `user.email` so that the workflow can make commits

## Inputs

| Input          | Description                    | Required |
|----------------|--------------------------------|----------|
| `github_token` | The github token to use.       | yes      |
| `username`     | Git `user.name` to configure.  | no       |
| `email`        | Git `user.email` to configure. | no       |

`username` is typically the name of the GitHub App with `[bot]` on the end, e.g. `cdp-github-action[bot]`.
`email` is typically `<install-id>+<username>@users.noreply.github.com`. The install ID can be found at `https://api.github.com/users/<username>`, e.g. `147416134+cdp-github-action[bot]@users.noreply.github.com`.

## How to use it

### Standard CI/CD workflow

```yaml
      - name: Check out code
        uses: DEFRA/cdp-build-action/checkout@stable

      - name: Setup Git
        uses: DEFRA/cdp-build-action/setup-git@stable
        with:
          email: ${{ env.cdp-gitbot-email }}
          username: ${{ env.cdp-gitbot-name }}
```
