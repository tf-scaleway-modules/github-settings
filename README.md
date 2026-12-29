# github-settings

GitHub settings of the [tf-scaleway-modules](https://github.com/tf-scaleway-modules) organization, as
code. It works with OpenTofu and with Terraform (>= 1.11).

| Managed here | File |
|---|---|
| Repositories: description, topics, squash merge only | `repositories.yaml`, `main.tf` |
| Rulesets: `main` (review, required checks) and `v*` tags (owners only) | `main.tf` |
| GitHub Actions: allowed actions, SHA pinning, read-only token | `repositories.yaml`, `main.tf` |
| Environments restricted to `main` and `v*` tags (never their secrets) | `main.tf` |
| Teams `maintainers` and `triage`, and their access (never their members) | `repositories.yaml`, `main.tf` |

Not managed here, because the provider does not support it or because it would publish private data:

- the security configuration `tf-scaleway-modules baseline`, applied by the organization to every
  current and new repository (Dependabot alerts, secret scanning, CodeQL, private vulnerability reporting);
- immutable releases, enforced by the organization on every repository;
- the approval of the CI runs of outside contributors;
- the organization profile, its members and the secrets.

## Usage

Only an organization owner can apply. The token needs the scopes `repo` and `admin:org`:

```sh
gh auth refresh -h github.com -s admin:org   # once
export GITHUB_TOKEN=$(gh auth token)

mise install
tofu init && tofu plan      # or: terraform init && terraform plan
tofu apply                  # or: terraform apply
```

Use one tool per state: OpenTofu and Terraform record different provider addresses.

## State

The state is local and is not committed. It is also disposable: `imports.tf` adopts whatever
already exists on GitHub, so another owner, another machine or the other tool can start from nothing:

```sh
scripts/import-ids.sh > import-ids.yaml.new && mv import-ids.yaml.new import-ids.yaml
tofu init && tofu plan      # imports only, no change
```

Two owners must not apply at the same time: a local state has no lock. Move to a remote backend when
that becomes a real need.

## Adding a module

1. Add it to `repositories.yaml` in a pull request.
2. Once merged, apply. The repository is created with every rule above.
3. Add the secret `GITLAB_MIRROR_SSH_KEY` to its environment `gitlab-mirror`.

Removing a repository from the file is refused by `prevent_destroy`.
