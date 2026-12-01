# Centralized Checkov Scan Action

This composite action provides a standardized wrapper for a pinned [Checkov](https://www.checkov.io/) CLI invocation. It centralizes the versioning and default configuration for Infrastructure as Code (IaC) security scanning across all workflows in this repository.

## Why Use This Action?

* **Single Source of Truth:** Manage the Checkov version (`3.3.9`) in one file rather than updating dozens of workflow files.
* **Consistent Policy:** Ensures that the Prisma API URL, output formats, and framework settings are identical across the organization.
* **Runner Compatibility:** Avoids the Docker-action path and problem matcher issues seen on persistent self-hosted runners.
* **Clean Workflows:** Reduces boilerplate code in your main CI/CD pipeline files.

## Inputs

| Input             | Description                                                                  | Required | Default                       |
|:------------------|:-----------------------------------------------------------------------------|:---------|:------------------------------|
| `quiet`           | If set to `true`, only display failed checks.                                | No       | `true`                        |
| `framework`       | The IaC framework to scan (e.g., `terraform`, `cloudformation`, `all`).      | No       | `terraform`                   |
| `output_format`   | The report format (`cli`, `json`, `sarif`).                                  | No       | `cli`                         |
| `prisma-api-url`  | The URL for the Prisma Cloud API endpoint.                                   | No       | `https://api0.prismacloud.io` |
| `custom_policies` | Whether to include the custom policies defined locally in this action.       | No       | `false`                       |
| `check`           | Specific check to run. No other checks will run.                             | No       | ``                            |
| `plan_file`       | Terraform plan file to scan (should be generated with terraform show -json). | No       | ``                            |

## Usage

To use this action, simply reference its local path in your workflow. Ensure you have performed a checkout step before running the scan.

```yaml
jobs:
  security-scan:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout Code
        uses: DEFRA/cdp-build-action/checkout@stable

      - name: Run Checkov Scan
        uses: DEFRA/cdp-build-action/tf-build/checkov@stable
```

## Custom policies

Additional policies can be defined in the `policies` folder. These can be either `yaml` or `python` format.
See [Custom Policies Overview](https://www.checkov.io/3.Custom%20Policies/Custom%20Policies%20Overview.html) for more details
on how to create custom policies.

### ENI Security Group Limit (CKV_AWS_CDP_001)

This policy checks all known terraform resources that attach security groups to an ENI haven't exceeded the 
`Security groups per network interface` quota limit
(currently set to `8` in [service_quotas.tf](https://github.com/DEFRA/cdp-tf-core/blob/main/service_quotas.tf)).

This needs to be run against a terraform plan so should be run after the tf-plan action, e.g.:

```yaml
steps:
  - name: Checkout
    uses: DEFRA/cdp-build-action/checkout@stable

  - name: Terraform - init
    id: tf-init
    uses: DEFRA/cdp-build-action/tf-build/init@stable

  - name: Terraform - plan
    id: tf-plan
    uses: DEFRA/cdp-build-action/tf-build/plan@stable

  - name: Terraform - checkov - plan
    id: checkov-plan
    uses: DEFRA/cdp-build-action/tf-build/checkov@stable
    with:
      custom_policies: 'true'
      check: CKV_AWS_CDP_001
      framework: terraform_plan
      plan_file: "${{ env.ENVIRONMENT }}.tfplan.json"
```
