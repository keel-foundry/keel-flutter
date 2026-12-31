# Instructions for AI agents working on Keel

This repository is the Keel CLI, its templates and its playbooks (not a Flutter app).

- Read `CONTRIBUTING.md` first. Layout: `lib/` and `bin/` (CLI), `templates/` (files the generators write), `ai/` (skills and rules shipped to users), `pr-policy/` (Node), `workflows/` (GitHub Actions examples), `tool/e2e.sh`.
- Verify a change in the narrowest place that covers it: `dart test`, `dart analyze`, `(cd pr-policy && node --test)`, and `tool/e2e.sh` for anything under `templates/`.
- Templates use `{{var}}`, `{{#if var}}...{{else}}...{{/if}}`, `[var]` in paths and the `.tmpl` suffix. The generated code must pass `flutter analyze` with no infos, except the notice that `package:flutter/material.dart` is deprecated (see `ROADMAP.md`).
- Keep content neutral: no company, product or personal names, no tool-specific wording in `ai/`.
- Do not commit, push or open PRs without the maintainer's explicit approval.
