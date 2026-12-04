# Copyright 2026 The Tekton Authors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Explicitly enrolled repositories for the security baseline tracked in
# https://github.com/tektoncd/plumbing/issues/3748.
resource "github_repository" "security" {
  for_each = var.repository_security

  name = each.key

  security_and_analysis {
    secret_scanning {
      status = each.value.secret_scanning
    }

    secret_scanning_push_protection {
      status = each.value.secret_scanning_push_protection
    }
  }

  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true

    # These optional attributes have defaults (including zero values) rather
    # than being computed from GitHub. Omission alone would reset UI settings.
    # Other omitted optional+computed attributes retain their remote values.
    ignore_changes = [
      description,
      homepage_url,
      has_issues,
      has_discussions,
      has_projects,
      has_downloads,
      has_wiki,
      is_template,
      allow_merge_commit,
      allow_squash_merge,
      allow_rebase_merge,
      allow_auto_merge,
      allow_update_branch,
      delete_branch_on_merge,
      merge_commit_title,
      merge_commit_message,
      squash_merge_commit_title,
      squash_merge_commit_message,
      auto_init,
      license_template,
      gitignore_template,
      archived,
      pages,
      template,
      security_and_analysis[0].advanced_security,
    ]
  }
}

resource "github_repository_vulnerability_alerts" "security" {
  for_each = var.repository_security

  repository = github_repository.security[each.key].name
  enabled    = each.value.vulnerability_alerts
}

resource "github_repository_dependabot_security_updates" "security" {
  for_each = var.repository_security

  repository = github_repository.security[each.key].name
  enabled    = each.value.dependabot_security_updates

  depends_on = [github_repository_vulnerability_alerts.security]
}

resource "github_workflow_repository_permissions" "security" {
  for_each = var.repository_security

  repository                       = github_repository.security[each.key].name
  default_workflow_permissions     = each.value.default_workflow_permissions
  can_approve_pull_request_reviews = each.value.can_approve_pull_request_reviews
}

import {
  for_each = var.repository_security
  to       = github_repository.security[each.key]
  id       = each.key
}

import {
  for_each = var.repository_security
  to       = github_repository_vulnerability_alerts.security[each.key]
  id       = each.key
}

import {
  for_each = var.repository_security
  to       = github_repository_dependabot_security_updates.security[each.key]
  id       = each.key
}

import {
  for_each = var.repository_security
  to       = github_workflow_repository_permissions.security[each.key]
  id       = each.key
}

# The GitHub provider does not currently expose private vulnerability
# reporting or secret-scanning validity checks. Its v6.13 implementation also
# does not write non-provider patterns despite exposing that schema. Those
# controls remain administrator settings until provider support is available.
