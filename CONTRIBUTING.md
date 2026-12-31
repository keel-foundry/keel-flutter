# Contributing to Keel

Thanks for helping. Keel has three kinds of content, and each has its own bar.

| Area | Where | Bar |
| --- | --- | --- |
| CLI | `lib/`, `bin/`, `test/` | Dart tests pass, `dart analyze` is clean |
| Templates (what the generators write) | `templates/` | The generated workspace analyzes and its tests pass: run `tool/e2e.sh` |
| Playbooks (skills and rules) | `ai/` | Tool-neutral, accurate, matches what the CLI really does |
| PR policy | `pr-policy/` | `node --test` passes |

## Setup

```bash
dart pub get
dart test
dart analyze
(cd pr-policy && node --test)
bash tool/e2e.sh     # needs Flutter and network access; takes a few minutes
```

Run the CLI from the checkout with `dart run bin/keel.dart <command>`, or set
`KEEL_HOME` to the checkout path when running a compiled binary.

## Guidelines

- **Never write outside the project.** Paths and names given by the user go through `lib/src/validation.dart` first.
- **Keep the generators deterministic.** Mechanical work (names, files, alphabetical wiring) belongs in the CLI. Judgment (which endpoint, which layer) belongs in a skill.
- **Templates are real files** under `templates/<set>/`, with the `.tmpl` suffix. `{{name}}` is a variable, `{{#if x}}...{{else}}...{{/if}}` a block, `[name]` in a path a variable. Dotfiles use a `dot_` prefix.
- **Do not add vendor-specific code** (analytics, crash reporting, auth providers) to the core modules. Propose it as an optional module in an issue first.
- **Playbooks stay tool-neutral.** No references to one assistant's features inside a skill. Tool differences belong in `lib/src/ai_installer.dart`.
- **No company, product or personal names** in templates, skills or tests. Use neutral examples (`orders`, `profile`, `com.example`).
- **Tests:** English `GIVEN / WHEN / THEN` groups, `// Arrange`, `// Act`, `// Assert`.
- Update `CHANGELOG.md` under "Unreleased", and `README.md` and `README.pt-BR.md` when the change affects what they show.

## Pull requests

Describe what changed and why, and say how you verified it (which of the checks
above you ran). Small PRs are reviewed faster. By contributing you agree that
your contribution is licensed under the MIT license.

## Merge policy

Only members of the `maintainers` team can merge. Maintainers merge their own pull
requests; contributors from outside the organization work from a fork, open a pull
request, and a maintainer reviews and merges it. Nobody force-pushes to `main`. The
repository settings that enforce this are in
[docs/repository-settings.md](docs/repository-settings.md).

## Adding support for an AI tool

1. Add its name to `aiToolNames` in `lib/src/ai_installer.dart`.
2. Map where it reads skills and instructions in `installAi`.
3. Add a test in `test/commands_test.dart` and a row in the table of `docs/guide.md`.
