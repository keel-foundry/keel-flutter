---
name: feature-module-generator
description: >-
  Creates a feature module (a package with all screen layers) in a Keel
  workspace. Use when asked to "create a feature/module X" that has a screen, to
  create a service, view model, repository, state, page, mapper or data source
  for a screen, or to generate a Response model from a JSON payload. The
  deterministic skeleton comes from `keel feature`; this skill covers the
  judgment: adapting the skeleton to the real endpoint, deciding optional
  layers and translating JSON contracts. For modules without screens use
  core-module-generator.
---

# Skill: feature-module-generator

Follow the architecture rules (`architecture` rule). The CLI does the mechanical
work; you do the judgment.

| Work | Who |
| --- | --- |
| Package skeleton, infra files, route + args, barrel export, workspace list, app pubspec and `main.dart` wiring (alphabetical) | `keel feature` |
| Screen tracking: `ScreenScopedTracking` in the DI, `screen_view` on success, error log on failure, and the test | `keel feature` |
| Events of components (buttons, banners) | you, with skill `tracking-assistant` |
| Real endpoint, fields, business rules, optional layers (UseCase, DataSource) | you |
| JSON to `Response` translation | you |
| Codegen, analyze, tests | you |

## Flow 1: create a feature

1. Collect: the feature name, an optional context (folder grouping), whether it has a local source (cache, storage, database) in addition to the API, and whether to generate tests.
2. Run the generator (never type the skeleton by hand):

```bash
keel feature orders                              # module/feature/orders
keel feature orders --context sales              # module/feature/sales/orders
keel feature orders --local-source --with-tests  # local + remote data sources, tests
keel feature orders --no-app-wiring              # package and routes only
keel feature orders --business-context sales    # area that owns the screen
```

   `--business-context` is a value of the `BusinessContext` enum in the `analytics` module (default `general`). The list is closed: ask the developer which area owns the screen and never guess. A new area is added to the enum first; the command lists the valid values when yours is unknown.

   - `--local-source` generates `LocalDataSource` and `RemoteDataSource` (interface + implementation each) and a repository that orchestrates them. Use it whenever the feature has any local source.
   - `--with-tests` generates the view model test (complete) and the two navigation test skeletons (scenarios left as TODO: fill them in).
3. Resolve and generate code:

```bash
flutter pub get
dart run melos generate
```

4. Adapt the example endpoint (`GET /<name>`, field `title`) to the real contract: Response, Model, Mapper, Service, State. Decide whether a UseCase is justified.
5. Validate: `flutter analyze` in the package, `dart run melos test`, `keel doctor`, `git status` (no `build/` staged).

If a wiring step prints `WARN (anchor not found, wire manually)`, do that step by hand following the pattern of the existing entries, in alphabetical order.

## Flow 2: a single class

No generator. Create only the requested file in the right folder (`data/service/`, `presentation/viewmodel/`, ...), following the layer rules and the generated skeleton as the living reference. If it depends on a class that does not exist, say so and offer to create it.

## Flow 3: Response from a JSON payload

Pure judgment. For each key of the JSON:

1. The Dart field name is the English `camelCase` translation of the key. When the literal translation is wrong in the domain, use the technical term (`valor` in a financial payload is `amount`, not `value`).
2. Keep the wire name: `@JsonKey(name: '<original key>')`.
3. Infer the type from the value. Missing or nullable fields are nullable or use `@Default`.
4. Nested objects become `@freezed` classes in the same file as the parent (own file only when shared). Lists of objects are `@Default([]) List<ItemResponse>`.
5. Never invent fields that are not in the JSON. No logic in a Response.

Then run `dart run melos generate` and offer to create the domain Model and Mapper.

## Embeddable section

When a feature is a block inside another module's screen rather than a whole screen: create a public `<Feature>Section` widget in `presentation/widget/` that mounts its own `FeatureProvider` and load like a Page, and export it from `lib/<feature>.dart`. The host imports only that barrel and writes `const <Feature>Section()`. Do not register a route just to preview it: test the widget directly.

## Checklist

- [ ] `keel feature` was used (or manual creation is justified).
- [ ] Example endpoint and field replaced with the real ones; optional layers decided.
- [ ] State data has one name: `model`, or the plural domain name for a collection.
- [ ] Nested objects live in their parent's file.
- [ ] From outside, the feature is imported only through its navigation or its barrel.
- [ ] No route registered only for development.
- [ ] `--business-context` confirmed with the developer; one `FeatureModule` and one view model per screen.
- [ ] Component events live in the mapper as `<element><Action>Analytics` (skill `tracking-assistant`).
- [ ] `melos generate` ran; `flutter analyze` is clean.
- [ ] Every dependency in the pubspec is imported by the package. Remove the ones the skeleton added and the feature does not use (for example `navigation` when it has no route).
- [ ] New view model and repository implementation have a mirrored test (skill `unit-test-generator`).
- [ ] No `build/` staged.
