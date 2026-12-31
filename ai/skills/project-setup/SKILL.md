---
name: project-setup
description: >-
  Creates and operates a Keel workspace: scaffolding a new Flutter project
  (`keel init`), running the commands of the workspace, installing the AI
  playbooks and CI. Use when asked to start a new Flutter project with this
  architecture, to add the app/core/feature pieces, to rename or configure the
  workspace, or when the user is unsure which keel command to run.
---

# Skill: project-setup

## Command map

| Goal | Command |
| --- | --- |
| New workspace | `keel init <app_name> [--org com.acme] [--ds-prefix Ds] [--module-path module] [--ai kiro,claude] [--ci] [--no-samples]` |
| Feature with screen layers | `keel feature <name> [--context x] [--local-source] [--with-tests]` |
| Module without screens | `keel core <name>` |
| Design system component | `keel component <Name> --layer atoms\|molecules\|organisms` |
| Check conventions | `keel doctor` |
| Plug a vendor (analytics, logs, flags) | implement the provider in the app and register it in `CoreAppModule` (skills `tracking-assistant`, `feature-flags-assistant`) |
| Install or refresh AI playbooks | `keel ai install --tools kiro,claude,copilot,cursor,agents` / `keel ai update` |
| GitHub Actions + PR policy | `keel ci` |

Inside the workspace: `flutter pub get`, `dart run melos generate`, `dart run melos analyze`, `dart run melos test`. If the project uses FVM, prefix `flutter` and `dart` with `fvm`.

## `keel.yaml`

The only configuration file, at the workspace root:

```yaml
keel: 0.1.0
app: my_app          # directory and package name of the main app
org: com.example
module_path: module  # holds core/ and feature/
ds_prefix: Ds        # class prefix of design system classes
ai_tools: [kiro, claude]
```

The app name is not hardcoded anywhere in the generators: they read `app` from this file. To rename the app, rename its directory and package, update `app:` and the entries in the root `pubspec.yaml` `workspace:` list, then run `flutter pub get`.

## New project flow

If the product, the screens and the technology are not decided and written yet,
start with the skill `project-kickoff`. This flow is what comes after it.

1. Ask for the app name (`snake_case`), the organization and the AI tools in use.
2. Run `keel init`. It runs `flutter create` for the platform folders, writes the workspace and runs `flutter pub get`.
3. Create the first feature with `keel feature`, then `dart run melos generate` and `flutter run` from the app directory.
4. Shared services are registered in the app's `CoreAppModule` (generated): `Dio` (base URL from `--dart-define=API_BASE_URL`), `SessionCache`, and the analytics, observability and flags providers (debug-print or no-op until a vendor is plugged in). Call `SessionCache.clear()` on sign-out.
5. Ask which vendors the project uses and plug them in `CoreAppModule` (see `docs/plugging-providers.md`).

## Rules

- Never hand-create what a generator creates.
- Do not edit generated files (`*.g.dart`, `*.freezed.dart`).
- Add new workspace packages only through `keel`, so the `workspace:` list and wiring stay consistent.
- Commits, pushes and PRs follow `git-flow-assistant`.
