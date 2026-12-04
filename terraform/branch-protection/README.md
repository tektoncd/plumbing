# Terraform Branch Protection for TektonCD

Manages branch protection rules and an explicitly enrolled repository security
baseline for TektonCD using Terraform 1.7 or later.

## Protected Branches

- **main**: required status checks without requiring an up-to-date branch
- **release-v***: strict status checks, no force pushes

Neither rule requires native GitHub approving reviews; Tekton uses Prow labels.
Branch protection enrollment remains in `config/repo-checks.yaml`, including
`tekton-kueue` on this revision. The security pilot does not change that list,
branch patterns, or required checks.

## Repository Security Pilot

Only `tekton-kueue` is enrolled by default in `var.repository_security`. Each map
entry inherits secret scanning, push protection, vulnerability alerts, Dependabot
security updates, and read-only workflow permissions without PR approval rights.
An entry can override any of those settings explicitly. For example:

```hcl
repository_security = {
  tekton-kueue = {
    # An explicit exception; omitted settings retain the baseline.
    dependabot_security_updates = false
  }
}
```

Add later batches as map entries, after reviewing any exceptions. Security
enrollment is separate from branch protection enrollment and does not extend
automatically to all protected repositories. All four security resources use
the same keys for resources and imports.

The repository resource manages only the two scanning controls. Non-security
attributes with provider defaults are ignored during updates; omitted
optional/computed fields such as visibility, topics, and the default branch keep
their remote values. Repository deletion is blocked. The provider still sends
current metadata when it updates scanning, so this is not a security-only API
PATCH and concurrent UI changes between refresh and apply can still race.

## Usage

```bash
export GITHUB_TOKEN="ghp_..."
terraform init
terraform plan
terraform apply
```

## Maintenance

**Add branch protection:** Edit `config/repo-checks.yaml` → `repos` or `catalog_repos`

**Add status checks:** Edit the repository's checks in `config/repo-checks.yaml`

**Change settings:** Override in `terraform.tfvars` or modify `variables.tf`

**Update provider checksums:** Keep the selected provider version locked for both
automation and local development:

```bash
terraform providers lock -platform=linux_amd64 -platform=darwin_arm64
```

## Offline Checks

```bash
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
terraform test
```

Tests mock both GitHub provider configurations; they do not use credentials or
contact GitHub. They check pilot enrollment, baseline settings, per-repository
exceptions, and separation from branch protection enrollment.

## Automation

Runs daily via Tekton CronJob. See `tekton/cronjobs/dogfooding/terraform-branch-protection/`.
