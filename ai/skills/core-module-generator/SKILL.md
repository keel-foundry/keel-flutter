---
name: core-module-generator
description: >-
  Creates a simple module without a screen skeleton in a Keel workspace:
  typically a core module (storage, security, analytics, ...) or a reusable
  library. Use when asked to "create module X" that is not a screen feature.
  The package skeleton comes from `keel core`; this skill covers the judgment:
  real dependencies, folders under lib/, codegen and naming of contracts. For
  features with pages and view models use feature-module-generator.
---

# Skill: core-module-generator

| Work | Who |
| --- | --- |
| Package, pubspec, barrel, analysis options, passing test, workspace registration | `keel core` |
| Which internal dependencies it consumes | you |
| Which folders under `lib/`, and whether it needs codegen | you |

## Flow

```bash
keel core storage                              # module/core/storage
keel core storage --path module/core/storage   # explicit path
```

Then:

1. Edit `pubspec.yaml`: declare only the internal dependencies the module really uses, alphabetically (`common:`, `network:`).
2. Create the implementation folders directly under `lib/` (`data/`, `di/`, `client/`, ...). **No `lib/src/`**: encapsulation is done by the barrel, only what `lib/<name>.dart` exports is public.
3. Expose the public contract in the barrel, split into `// External Dependencies` and `// Internal Dependencies`, each alphabetical. Do not re-export workspace packages that consumers already import (`ambiguous_import`); re-export only external packages that are part of the contract.
4. If the module has `@freezed`, `@RestApi` or JSON annotations, add the generators under `dev_dependencies` (`build_runner`, `freezed`, `json_serializable`, `retrofit_generator`, without versions) and run `dart run melos generate`. Skip codegen for pure logic or UI modules.
5. Validate: `flutter pub get`, `flutter analyze`, the test passes, `keel doctor`, no `build/` staged.

## The standard modules: specifications, not dependencies

A workspace normally has `common`, `navigation`, `network`, `design_system`,
`analytics`, `observability`, `tracking` and `feature_flags`. `keel init` generates
them, but they are ordinary packages that belong to the project: Keel is never a
dependency. When a project does not use the generator, or wants a different
design, create its own version from the specification of each module and adapt
freely, keeping the contracts the features rely on:

- `references/common.md`
- `references/navigation.md`
- `references/network.md`
- `references/design-system.md`
- `references/analytics.md`
- `references/observability.md`
- `references/tracking.md`
- `references/feature-flags.md`

Read only the specification of the module you are creating.

## Naming of contracts and implementations

| Role | Pattern | Examples |
| --- | --- | --- |
| API the features use | domain name, no suffix | `FeatureFlags`, `LinkLauncher` |
| Contract of an external tool, hidden from the host | `<Capability>Provider` | `FlagsProvider`, `AnalyticsProvider` |
| Implementation backed by a tool | `<Tool><Contract>` | `RemoteConfigFlagsProvider` |
| Single implementation, no tool | `<Contract>Impl` | `FeatureFlagsImpl` |
| Source of a value (token, device data) | `<Value>Source` | `BootstrapTokenSource` |
| Utility implementations | `NoOp<Contract>`, `DebugPrint<Contract>` | `NoOpAnalyticsProvider` |

"Provider" is reserved for tool contracts and their implementations; something that only supplies a value is a `Source`. Never combine suffixes (`CafFaceAuthProvider`, not `CafFaceAuthProviderImpl`).

## Conventions

- Dependency direction: a specialized core may depend on a more generic one (`security -> network`). Never core -> feature.
- The module name describes the capability and does not collide with a platform term used with another meaning (a module that opens external URLs is `external_links`, not `linking`).
- Executable sample or demo apps are not packages: create them with `flutter create`, name the package after its folder, add `resolution: workspace`, and register the path in the root `workspace:` list. They depend on the design system or core, never the other way around.

## Checklist

- [ ] `keel core` ran; the pubspec lists the real internal dependencies, alphabetically.
- [ ] Folders directly under `lib/`; barrel updated; no `lib/src/`.
- [ ] Names follow the table above.
- [ ] Codegen only if there are annotations.
- [ ] Every declared dependency is imported (`lib/` for `dependencies`, `test/` for `dev_dependencies`).
- [ ] Tests mirror `lib/`.
- [ ] `flutter analyze` is clean and the test passes.
