---
name: changelog-writer
description: >-
  Writes the changelog of a release in a fixed format with an external section
  (store-facing, no jargon) and an internal section (technical), plus the list
  of related PRs. Use when asked to generate, draft or update a changelog or
  release notes for a version.
---

# Skill: changelog-writer

## Inputs

Ask for what is missing:

1. Version number.
2. Release date: do not ask, use today's date (`YYYY-MM-DD`).
3. Link of the release candidate PR.
4. Links of the PRs in the release.
5. Description or context of each PR (ticket, technical notes). Read the PR diffs when the description is thin.

## Format

```markdown
**Version:** X.Y.Z

**Platforms:** Android and iOS

**Release date:** YYYY-MM-DD

**External changelog**

- **Short, friendly title:** user-facing description of the benefit, no technical terms.

**Internal changelog**

- **Descriptive title [TICKET]:** what was done, modules and files affected, approach, feature flags, backward compatibility.

**Related PRs**

- [Release Candidate X.Y.Z](link)
- [Added: [TICKET] Short description #123](link)
```

## Rules

- **External** (shown in the store): accessible language, focused on the perceived benefit. Omit purely internal changes (CI/CD, refactors, tests, log levels, build settings).
- **Internal** (developers): ticket in brackets, technical approach, affected modules, relevant decisions, feature flags and backward compatibility. Group by theme (navigation, payments, CI/CD).
- **PRs**: the release candidate comes first. Each PR carries a semantic prefix (`Added`, `Changed`, `Fixed`, `Removed`) and is a clickable link.
- Header fields on separate bold lines, a blank line between sections, list items start with `-`.

## Handoffs

The candidate PR must already be open (its link is mandatory input). After the changelog, remind the developer of the next steps: approval of the candidate, merge into `main`, publishing (skill `github-release-creator`) and the final back merge.
