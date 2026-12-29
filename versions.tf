terraform {
  required_version = ">= 1.11"

  required_providers {
    github = {
      source = "integrations/github"
      # Exact pin: OpenTofu and Terraform use different registries, so no lock file is committed.
      version = "6.13.0"
    }
  }
}

# Token: GITHUB_TOKEN, scopes "repo" and "admin:org" (README.md).
provider "github" {
  owner = local.organization
}
