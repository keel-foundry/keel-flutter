# Security policy

## Reporting a vulnerability

Do not open a public issue. Report it privately through GitHub: on this
repository, open the **Security** tab and choose **Report a vulnerability**.

Include the affected version, steps to reproduce and the impact. You will get an
acknowledgement, and a fix or a mitigation plan, as soon as maintainers can.

Maintainers: enable **Private vulnerability reporting** in the repository settings
(see [docs/repository-settings.md](docs/repository-settings.md)), otherwise the
button above does not exist.

## Scope

Keel writes files in your project and, with `keel ci`, installs GitHub Actions
workflows. In scope: path handling that could write outside the project, template
output that creates insecure defaults (for example a workflow with excessive
permissions), and the PR policy code that runs in CI.

## Design notes

- The generated workflows use the `pull_request` event with read-only
  permissions. Do not change them to `pull_request_target` while running code
  from the PR.
- PR data reaches the policy only through environment variables, never through
  shell interpolation.
- `keel ai` never overwrites a file you edited unless you pass `--force`.
