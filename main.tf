resource "github_repository" "this" {
  for_each = local.repositories

  name         = each.key
  description  = each.value.description
  homepage_url = try(each.value.homepage, startswith(each.key, "terraform-scaleway-") ? "https://registry.terraform.io/modules/${local.organization}/${trimprefix(each.key, "terraform-scaleway-")}/scaleway" : null)
  topics       = try(each.value.topics, [])
  visibility   = "public"

  has_issues      = true
  has_discussions = try(each.value.discussions, false)
  has_projects    = false
  has_wiki        = false

  # Squash only: the pull request title becomes the commit and the changelog entry.
  allow_squash_merge          = true
  allow_merge_commit          = false
  allow_rebase_merge          = false
  allow_auto_merge            = false
  allow_update_branch         = true
  delete_branch_on_merge      = true
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "BLANK"

  # Contributors sign neither their commits nor a DCO.
  web_commit_signoff_required = false

  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_actions_repository_permissions" "this" {
  for_each = local.repositories

  repository           = github_repository.this[each.key].name
  enabled              = true
  allowed_actions      = "selected"
  sha_pinning_required = true

  allowed_actions_config {
    github_owned_allowed = true
    verified_allowed     = false
    patterns_allowed     = local.settings.allowed_actions
  }
}

resource "github_workflow_repository_permissions" "this" {
  for_each = local.repositories

  repository                       = github_repository.this[each.key].name
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false
}

resource "github_repository_ruleset" "main" {
  for_each = local.repositories

  name        = "main"
  repository  = github_repository.this[each.key].name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  # Owners can merge a pull request without a second review, never push directly.
  bypass_actors {
    actor_type  = "OrganizationAdmin"
    bypass_mode = "pull_request"
  }

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true

    pull_request {
      allowed_merge_methods             = ["squash"]
      dismiss_stale_reviews_on_push     = true
      require_code_owner_review         = true
      require_last_push_approval        = false
      required_approving_review_count   = 1
      required_review_thread_resolution = true
    }

    required_status_checks {
      strict_required_status_checks_policy = false
      do_not_enforce_on_create             = false

      dynamic "required_check" {
        for_each = local.required_checks[each.key]
        content {
          context        = required_check.value
          integration_id = local.actions_app_id
        }
      }
    }
  }
}

# Only the owners create a release tag, and nobody else moves or deletes one.
resource "github_repository_ruleset" "release_tags" {
  for_each = local.repositories

  name        = "release-tags"
  repository  = github_repository.this[each.key].name
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  bypass_actors {
    actor_type  = "OrganizationAdmin"
    bypass_mode = "always"
  }

  rules {
    creation         = true
    update           = true
    deletion         = true
    non_fast_forward = true
  }
}

resource "github_repository_environment" "this" {
  for_each = local.environments

  repository  = github_repository.this[each.value.repository].name
  environment = each.value.environment

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "main" {
  for_each = local.environments

  repository     = each.value.repository
  environment    = github_repository_environment.this[each.key].environment
  branch_pattern = "main"
}

resource "github_repository_environment_deployment_policy" "tags" {
  for_each = { for key, value in local.environments : key => value if value.tags }

  repository  = each.value.repository
  environment = github_repository_environment.this[each.key].environment
  tag_pattern = "v*"
}

resource "github_team" "this" {
  for_each = local.settings.teams

  name        = each.key
  description = each.value
  privacy     = "closed"
}

resource "github_team_repository" "this" {
  for_each = local.team_repositories

  team_id    = github_team.this[each.value.team].id
  repository = github_repository.this[each.value.repository].name
  permission = each.value.permission
}
