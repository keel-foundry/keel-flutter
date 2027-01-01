# Keel: the full guide

**A keel for Flutter apps**: an opinionated modular architecture, a CLI that
scaffolds it, and playbooks that teach AI coding assistants to follow it.

[Back to the README](../README.md)

## Why "Keel"

A keel is the structural beam along the bottom of a ship's hull. It gives the ship
stability and keeps it on course while wind, waves and cargo change. That is the
role of the architecture in an app: the backbone that keeps the project steady
and heading the same way as the team and the codebase grow.

## What it is

Starting a Flutter app well means making the same decisions every time: how to
split packages, where state lives, how screens get their dependencies, how
navigation, networking, analytics and feature flags are organized, and how to keep
all of that consistent as the team and the code grow. Keel packages those
decisions so you start from a working, tested structure instead of an empty
project, and so people and AI assistants keep following it.

It has three parts:

1. **A workspace template.** `keel init` creates a Dart pub workspace (managed with
   Melos) with an app and the core modules every app needs.
2. **Generators.** `keel feature`, `keel core` and `keel component` create the
   files, register the package in the workspace and wire it into the app, with
   alphabetical insertion so diffs stay small. `keel doctor` checks that the
   conventions still hold.
3. **Playbooks for AI tools.** Skills and rules written once in the open Agent
   Skills format (`SKILL.md`) and installed in the layout each tool reads: Kiro,
   Claude Code, GitHub Copilot, Cursor, Codex and anything that reads `AGENTS.md`.

### Your project owns the code

Keel is **not a library and not a dependency**. Nothing in your app imports from
Keel, and Keel is never in your `pubspec.yaml`. The CLI generates the modules
(`common`, `navigation`, `analytics`, ...) as ordinary packages inside your
workspace, and from that moment they are yours: change, rename or delete anything.
The guidelines in `ai/` describe what each module must provide, so you or your AI
assistant can also write your own version without using the generators. Upgrading
Keel never changes your code; read the [CHANGELOG](../CHANGELOG.md) and apply what
you want.

### Vendor independence

Analytics, logging and feature flags are **contracts, not SDKs**. The modules
`analytics`, `observability` and `feature_flags` define a provider interface and
ship a no-op and a debug implementation. Your app implements the interface with
the SDK you choose (Firebase, Sentry, Datadog, LaunchDarkly, ...) and registers it
in one file. Features only talk to the contract, so swapping a vendor never
touches a feature. See [docs/plugging-providers.md](plugging-providers.md).

### Stack and architecture

Clean Architecture adapted to feature modules. `flutter_bloc` (Cubit),
`get_it` (one DI scope per screen), `go_router`, `dio` with `retrofit`, and
`freezed`. The rules are in [`ai/rules/architecture.md`](../ai/rules/architecture.md)
and [`ai/rules/code-style.md`](../ai/rules/code-style.md): the same text the AI
tools receive.

## Install

Requires Dart 3.12+ and Flutter 3.44+ (the generated project targets them), on
Windows, macOS or Linux. Last tested with Flutter 3.50.0, on Windows.

```bash
dart pub global activate --source git https://github.com/keel-foundry/keel-flutter
keel --version
```

Make sure the pub cache `bin` directory is on your `PATH`
(`~/.pub-cache/bin`). To run from a checkout instead:
`dart run bin/keel.dart <command>`.

## Quick start

```bash
keel init my_app --org com.acme --ai kiro,claude --ci
cd my_app
keel feature orders --context sales --with-tests
dart run melos generate          # freezed, json_serializable, retrofit
dart run melos analyze
dart run melos test
cd my_app && flutter run
```

`keel init` runs `flutter create` for the Android and iOS folders and
`flutter pub get`. With FVM, pass `--flutter "fvm flutter"`. Set the API address
with `--dart-define=API_BASE_URL=https://api.example.com`.

## Commands

| Command | What it does |
| --- | --- |
| `keel init <app_name>` | New workspace. Options: `--org`, `--module-path`, `--ds-prefix`, `--ai`, `--ci`, `--no-samples`, `--no-platforms`, `--no-pub-get`, `--flutter`. |
| `keel feature <name>` | Feature package with data, domain, presentation and DI layers, its route, screen tracking and the wiring. `--context`, `--business-context`, `--local-source`, `--with-tests`, `--no-app-wiring`. |
| `keel core <name>` | Module without screens. `--path` puts it in another directory of the project. |
| `keel component <Name> --layer atoms\|molecules\|organisms` | Design system component, barrel export, widget test and its story in the storybook. |
| `keel doctor` | Checks the workspace list, the app wiring and the feature import rule. Exit code 1 on problems. |
| `keel ai install\|update\|list` | Installs the skills and rules for your AI tools. |
| `keel ci` | Installs the GitHub Actions workflows and the PR policy under `.github/`. |

## What `keel init` creates

```
my_app/                      workspace root
├── keel.yaml                the project configuration
├── pubspec.yaml             workspace members and dependency constraints
├── my_app/                  the app: router, CoreAppModule (vendors are plugged here)
└── module/
    ├── core/
    │   ├── common/          Result, runCatching, FeatureModule, FeatureProvider, SessionCache
    │   ├── navigation/      AppRoute, FeatureNavigation, GoRouteWithArgs, NavigationGraph
    │   ├── network/         NetworkClient (Dio), Retrofit and JSON re-exports
    │   ├── design_system/   tokens and components
    │   ├── analytics/       events, scoped trackers, AnalyticsProvider contract
    │   ├── observability/   logs, scoped loggers, ObservabilityProvider contract
    │   ├── tracking/        composes analytics and observability for a screen
    │   └── feature_flags/   typed flag catalog, FeatureFlags, FlagsProvider contract
    └── feature/
        └── sales/orders/    one package per feature
└── sample/
    ├── my_app_design_system_sample_app/   storybook: a catalog of the design system components
    └── my_app_screens_sample_app/         placeholder for a catalog of the app's screens
```

Every project gets its own copy of the sample apps. They are development tools:
they depend on the design system, and nothing depends on them.

A generated feature (`keel feature orders`) contains:

```
lib/
├── core/navigation/orders_navigation.dart       its routes
└── screen/orders/
    ├── data/       response, mapper, service (Retrofit), repository implementation
    ├── domain/     model, repository contract
    ├── presentation/  page, view model (Cubit), state (freezed)
    └── di/         FeatureModule: dependencies and tracking of the screen
```

## Configuration

One file, `keel.yaml`, at the workspace root:

```yaml
keel: 0.1.0
app: my_app          # directory and package name of the main app
org: com.acme
module_path: module  # holds core/ and feature/
ds_prefix: Ds        # class prefix of design system classes (DsButton)
ai_tools: [kiro, claude]
```

Nothing in the generators depends on a hardcoded app name: they read it from this
file.

## AI tools

```bash
keel ai install --tools kiro,claude,copilot,cursor,agents
keel ai update           # after upgrading Keel
```

| Tool | Skills | Rules |
| --- | --- | --- |
| `agents` (Codex and any `AGENTS.md` reader) | `.agents/skills/` | `AGENTS.md` |
| `kiro` | `.kiro/skills/` | `.kiro/steering/keel-*.md` |
| `claude` | `.claude/skills/` | `CLAUDE.md` |
| `copilot` | `.agents/skills/` | `.github/copilot-instructions.md` |
| `cursor` | `.agents/skills/` | `.cursor/rules/keel-*.mdc` |

Instruction files are updated only between the `keel:begin` and `keel:end`
markers, so your own text stays. Skill and rule files are tracked in
`.keel/manifest.json`: if you edit one, `keel ai update` skips it unless you pass
`--force`.

Bundled skills: `feature-module-generator`, `core-module-generator`,
`component-generator`, `unit-test-generator`, `tracking-assistant`,
`feature-flags-assistant`, `project-kickoff`, `design-review`, `project-setup`,
`git-flow-assistant`, `github-release-creator`, `changelog-writer`.

To start an app from an idea, use `project-kickoff` before `keel init`: it decides
the product, the map of the screens, the layout, the technology and the tasks, in
that order, and writes each one in `docs/`. It also says how to keep
`docs/history.md`: what changed, why, and what was tried and refused.

To know if a screen is good, use `design-review` on the drawing and again on the
finished screen: it grades eight areas from 0 to 10 against published criteria and
says what to fix. The target is 9 or more in every area.

## CI

`keel ci` copies `ci.yml` (format check, analyze, test) and `pr-standards.yml`
to `.github/workflows/`, and the PR policy to `.github/pr-policy/`. The policy
checks the branch name, the PR title, the allowed source and target branches and
the PR size, all configurable in `policy.config.json`. See
[pr-policy/README.md](../pr-policy/README.md).

## Developing Keel

```bash
dart pub get
dart test
dart analyze
(cd pr-policy && node --test)
bash tool/e2e.sh     # builds a full workspace and analyzes and tests it (needs Flutter)
```
