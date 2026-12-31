# Repository settings

Who can change what:

- **Members of the `maintainers` team** merge pull requests themselves, without
  anyone else's approval.
- **Everyone else** (people outside the organization) cannot merge or push. They
  fork the repository, open a pull request from the fork, and a maintainer reviews
  and merges it.

Files cannot enforce this by themselves: it comes from the repository permissions
and the ruleset below. Configure them once, right after creating the repository.

## Organization

The repository lives in the `keel-foundry` organization, so no personal account
owns it. Before the first push:

1. Create the team `maintainers` (Organization > Teams, visibility **Visible**) and
   add the people who may merge.
2. Give the team **Maintain** permission on the repository (Settings >
   Collaborators and teams). Write access is what allows merging.
3. Set the organization's base permission to **Read** (Organization > Settings >
   Member privileges), so members get write access only through teams.
4. Use a neutral author for commits: `git config user.name` and `user.email` with
   the account's `noreply` address, before the first commit.

Other implementations of Keel (other languages or stacks) go in their own
repositories of the same organization, for example `keel-flutter` today and
`keel-<stack>` later, each with these same settings.

## Branch ruleset for `main`

Settings > Rules > Rulesets > New branch ruleset, target branch `main` (and
`develop`, if you use it):

- **Restrict deletions** and **Block force pushes**.
- **Require a pull request before merging**, with **0 required approvals**, so
  a maintainer can merge their own pull request. Leave **Require review from Code
  Owners** off.
- **Require status checks to pass** once the repository has CI jobs, so a broken
  change cannot be merged by anyone.
- **Require conversation resolution before merging**.

Outside contributors have no write access, so none of this lets them merge: the
ruleset only protects the branch from accidents (a force push, a deletion, a merge
with failing checks).

If you want every pull request reviewed by a second person later, raise the
approvals to 1 and turn on **Require review from Code Owners**; `CODEOWNERS`
already points to the team.

## Repository options

- Settings > General > Pull Requests: allow only the merge method you want (squash
  is the simplest to read) and enable **Automatically delete head branches**
  (`gh repo edit <owner>/<repo> --delete-branch-on-merge`). The ruleset above keeps
  the long-lived branches safe from it.
- Settings > Actions > General: set "Workflow permissions" to **Read repository
  contents**, and "Fork pull request workflows from outside collaborators" to
  **Require approval for all outside collaborators**, so a fork's workflow does not
  run until a maintainer allows it.
- Settings > Code security: enable **Private vulnerability reporting**,
  **Dependabot alerts** and **Secret scanning with push protection**.
- Settings > Collaborators and teams: do not add individual outside collaborators
  with write access. Contributors work from forks.

## Releases

Tags and releases are created by a maintainer after the merge, never from a
contributor's branch.
