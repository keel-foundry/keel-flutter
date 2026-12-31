---
name: git-flow-assistant
description: >-
  Creates branches, commits and opens pull requests following a GitFlow-style
  convention with enforceable names: branch `<type>/<TICKET>/<description>`,
  PR title `<Type>: [TICKET] <Description>`, correct merge target, back merge
  and release candidate flows. Use when asked to create a branch, start a
  feature/hotfix, commit, open a PR, do a back merge, open a release candidate,
  or to tell the right branch name or PR title for a task. Matches the checks
  of the bundled PR policy (`keel ci`).
---

# Skill: git-flow-assistant

Nothing here writes to the remote without the developer's approval. Show a
preview (files, diff summary, proposed message or PR text) and wait for an
explicit "ok" before every commit, push and PR. An approval for one change does
not carry over to the next.

## Safety rules

- Never commit secrets or credential files (`.env*`, keystores, tokens, private keys).
- Never run destructive git commands unless explicitly asked: `push --force`, `reset --hard`, `clean -f`, deleting a branch that was not merged, re-tagging.
- Never edit `.github/workflows/` without flagging it and getting approval: those files usually need a specific reviewer.
- The developer decides what goes in. Do not `git add .` blindly: stage the files of the agreed change. Do not "fix" unrelated code. Prefer new commits over `--amend`; amend only your own unpushed commits when asked.

## Conventions (defaults of the PR policy)

Edit `.github/pr-policy/policy.config.json` to change them for your team.

| Item | Pattern | Example |
| --- | --- | --- |
| Branch | `<type>/<TICKET>/<description-in-kebab-case>`, type is `feature`, `fix`, `hotfix`, `chore` or `docs` | `feature/PAY-123/add-card-form` |
| Release branch | `release/<x.y.z>` | `release/2.4.0` |
| Back merge branch | `back-merge/<x.y.z>` | `back-merge/2.4.0` |
| PR title | `<Type>: [<TICKET>] <Description>`, type is `Added`, `Changed`, `Fixed` or `Removed` | `Fixed: [PAY-123] Fix crash on empty cart` |

Long-lived branches are `develop` and `main`.

| Source | Allowed targets |
| --- | --- |
| `feature/*`, `fix/*`, `chore/*`, `docs/*` | `develop` |
| `hotfix/*` | `main` |
| `release/*` | `main` |
| `develop` | `release/*` |
| `back-merge/*` | `develop` |

A feature normally starts from `develop`. When it depends on another feature whose PR is still open, start it from that branch and target the same base afterwards (say so in the PR).

## Flow: create a branch

1. Ask for the ticket and what the change does. Derive type and kebab-case description; confirm the name.
2. Check `git status`. If there are uncommitted changes from another task, stop and ask: do not mix them in.
3. `git switch -c <name> origin/develop` (or the right base).

## Flow: commit (only when asked)

1. Show `git status --short` and the diff summary of exactly what you will stage.
2. Message: English, one line, imperative, summarizing the whole change (`add card form validation`), derived from the real diff.
3. Write the message to a file and use `git commit -F <file>` when it contains shell-special characters.
4. Wait for "ok", then stage the named files and commit.

## Flow: open a PR

1. `gh auth status` must be logged in; otherwise guide the developer, never bypass.
2. Check the branch against the table above and the title against the pattern.
3. Derive the description from `git diff <base>..HEAD`, not from commit messages. If a commit message contradicts the diff, the diff wins.
4. If the change makes the README wrong or incomplete (a command, a requirement, a feature it shows), update it in the same PR, in every language it exists in. A change the README does not show needs no edit there.
5. Body: ticket link, description, evidence (screenshots or recordings, only if the developer provides them: never invent them), feature flag info (only if the developer provides it).
6. Show the preview; after "ok", write the body to a temporary file and run `gh pr create --base <target> --title "<title>" --body-file <file>`. Remove the file afterwards.

## Flow: after the merge

The branch of a merged PR is deleted; `main`, `develop` and any other long-lived branch never are.

1. Turn it on once per repository, with the owner's approval: Settings > General > **Automatically delete head branches**, or `gh repo edit <owner>/<repo> --delete-branch-on-merge`. Protect the long-lived branches from deletion first, because they can also be the source of a PR.
2. Confirm that the PR is merged (`gh pr view <number> --json state`) and that the remote branch is gone. GitHub may not delete it when the merge was made outside its button: then `git push origin --delete <branch>`.
3. `git switch <base>`, `git pull --ff-only`, `git fetch --prune`, `git branch -d <branch>`. If `-d` refuses, there are commits that were not merged, or the merge was a squash: compare with the PR before doing anything else, and never go straight to `-D`.

## Flow: back merge (`main` -> `develop`)

After a release is merged to `main`, `develop` may be behind.

1. `git fetch`, then check that `main` has commits `develop` lacks (`git log develop..origin/main`).
2. Create `back-merge/<x.y.z>` from `develop`, merge `origin/main` into it.
3. On conflicts, stop and show them. Do not resolve silently.
4. Preview, then PR `back-merge/<x.y.z>` -> `develop`.

## Flow: release candidate

"Create a release" is ambiguous. Detect the state first:

| State | Meaning | Do |
| --- | --- | --- |
| Tag `x.y.z` of the version in `main` already published, no release PR open | the current version shipped: cut the next candidate | this flow |
| Candidate merged into `main` and the tag missing | time to publish | skill `github-release-creator` |
| Anything else (candidate open and unmerged, only a legacy per-platform tag exists, doubt) | ambiguous | stop and ask, showing the detected state |

Candidate flow:

1. Do the back merge first if `main` is ahead of `develop`.
2. Branch `release/<x.y.z>` from `develop`. Bump `version` in the app `pubspec.yaml` (`x.y.z+build`). The build number is what the stores receive, so it must be the same on Android and iOS and must never be equal to or lower than the build of a previous release. If your pipeline queries the stores for the next number instead, say so in the PR.
3. Preview the bump, commit after "ok".
4. Open the PR `release/<x.y.z>` -> `main`, titled `Release Candidate <x.y.z>`.
5. Remind the developer of the next steps: changelog (skill `changelog-writer`), approval, merge to `main`, publish (skill `github-release-creator`), final back merge.

## Local gate before pushing

Run the policy locally to avoid a failing check: see `.github/pr-policy/README.md`. At minimum `flutter analyze` and `dart run melos test` must pass.
