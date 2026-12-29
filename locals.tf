locals {
  organization = "tf-scaleway-modules"

  settings     = yamldecode(file("${path.module}/repositories.yaml"))
  import_ids   = yamldecode(file("${path.module}/import-ids.yaml"))
  repositories = local.settings.repositories

  modules = { for name, repository in local.repositories : name => repository if startswith(name, "terraform-scaleway-") }

  # GitHub Actions app: a check is accepted only from it.
  actions_app_id = 15368

  required_checks = {
    for name, repository in local.repositories : name =>
    try(repository.required_checks, ["PR title / Conventional Commits", "CI / Required"])
  }

  # Every environment holding secrets is restricted to main, and to v* tags where releases need it.
  environments = merge(
    { for name, _ in local.modules : "${name}:gitlab-mirror" => {
      repository = name, environment = "gitlab-mirror", tags = true
    } },
    { for name, repository in local.modules : "${name}:scaleway-sandbox" => {
      repository = name, environment = "scaleway-sandbox", tags = true
    } if try(repository.integration, false) },
    { ".github:updatecli" = { repository = ".github", environment = "updatecli", tags = false } },
  )

  team_repositories = merge([
    for team, permission in { maintainers = "push", triage = "triage" } : {
      for name, _ in local.repositories : "${team}:${name}" => { team = team, repository = name, permission = permission }
    }
  ]...)
}
