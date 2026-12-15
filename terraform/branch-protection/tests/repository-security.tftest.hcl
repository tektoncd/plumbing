mock_provider "github" {}

mock_provider "github" {
  alias = "catalog"
}

# Import calls cannot use a mock provider directly. Resource-wide overrides
# supply the imported state while Terraform still plans the real configuration.
override_resource {
  target = github_repository.security
}

override_resource {
  target = github_repository_vulnerability_alerts.security
}

override_resource {
  target = github_repository_dependabot_security_updates.security
}

override_resource {
  target = github_workflow_repository_permissions.security
}

override_resource {
  target = github_branch_protection.main
}

override_resource {
  target = github_branch_protection.releases
}

override_resource {
  target = github_branch_protection.catalog_main
}

run "security_pilot" {
  command = plan

  assert {
    condition     = keys(github_repository.security) == ["tekton-kueue"]
    error_message = "The security pilot must enroll only tekton-kueue."
  }

  assert {
    condition = (
      github_repository.security["tekton-kueue"].security_and_analysis[0].secret_scanning[0].status == "enabled" &&
      github_repository.security["tekton-kueue"].security_and_analysis[0].secret_scanning_push_protection[0].status == "enabled" &&
      github_repository_vulnerability_alerts.security["tekton-kueue"].enabled &&
      github_repository_dependabot_security_updates.security["tekton-kueue"].enabled &&
      github_workflow_repository_permissions.security["tekton-kueue"].default_workflow_permissions == "read" &&
      !github_workflow_repository_permissions.security["tekton-kueue"].can_approve_pull_request_reviews
    )
    error_message = "The pilot must enforce all baseline security settings."
  }
}

run "repository_exceptions" {
  command = plan

  variables {
    repository_security = {
      tekton-kueue = {}
      exception-repo = {
        secret_scanning                  = "disabled"
        secret_scanning_push_protection  = "disabled"
        vulnerability_alerts             = false
        dependabot_security_updates      = false
        default_workflow_permissions     = "write"
        can_approve_pull_request_reviews = true
      }
    }
  }

  assert {
    condition = (
      keys(github_repository.security) == ["exception-repo", "tekton-kueue"] &&
      keys(github_repository_vulnerability_alerts.security) == keys(github_repository.security) &&
      keys(github_repository_dependabot_security_updates.security) == keys(github_repository.security) &&
      keys(github_workflow_repository_permissions.security) == keys(github_repository.security)
    )
    error_message = "Each security resource must use the explicitly enrolled map."
  }

  assert {
    condition = (
      github_repository.security["exception-repo"].security_and_analysis[0].secret_scanning[0].status == "disabled" &&
      github_repository.security["exception-repo"].security_and_analysis[0].secret_scanning_push_protection[0].status == "disabled" &&
      !github_repository_vulnerability_alerts.security["exception-repo"].enabled &&
      !github_repository_dependabot_security_updates.security["exception-repo"].enabled &&
      github_workflow_repository_permissions.security["exception-repo"].default_workflow_permissions == "write" &&
      github_workflow_repository_permissions.security["exception-repo"].can_approve_pull_request_reviews &&
      github_repository_vulnerability_alerts.security["tekton-kueue"].enabled
    )
    error_message = "Explicit exceptions must not change another repository's baseline."
  }

  assert {
    condition = (
      toset(keys(github_branch_protection.main)) == toset(local.tektoncd_repos) &&
      toset(keys(github_branch_protection.releases)) == toset(local.tektoncd_repos) &&
      toset(keys(github_branch_protection.catalog_main)) == toset(local.catalog_repos) &&
      !contains(keys(github_branch_protection.main), "exception-repo")
    )
    error_message = "Security enrollment must not expand branch protection enrollment."
  }
}
