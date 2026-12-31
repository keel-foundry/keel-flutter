---
name: feature-flags-assistant
description: >-
  Creates, reads, tests and removes feature flags in a Keel workspace using the
  vendor-independent `feature_flags` module: a typed catalog (`AppFlags`), the
  `FeatureFlags` API and a `FlagsProvider` contract. Use when asked to add a
  feature flag, gate a feature behind a flag, read a flag in a view model or
  repository, test code that depends on a flag, remove a flag, or plug a
  remote-config vendor.
---

# Skill: feature-flags-assistant

## How it is built

```
feature  ->  FeatureFlags.isEnabled(AppFlags.x)
                      |
                FlagsProvider            <- contract (interface)
                      |
           vendor implementation         <- plugged in the app
```

- `AppFlags` is the only place flags are declared: `FeatureFlag<T>(key:, defaultValue:)` with `T` of `bool`, `String` or `int`.
- `FeatureFlags` resolves the vendor value and falls back to the default when the value is missing, not fetched yet, or of the wrong type. A feature never handles that.
- Providers shipped: `NoOpFlagsProvider` (everything uses defaults, the generated app's default) and `InMemoryFlagsProvider` (tests, local overrides).
- A vendor SDK appears only in the app's `CoreAppModule`.

## Plug a vendor

1. In the app, create `FirebaseFlagsProvider implements FlagsProvider` (or any vendor): `boolValue`, `stringValue` and `intValue` read from the SDK's cache synchronously, `refresh` fetches and activates.
2. Register it in `CoreAppModule` in place of `NoOpFlagsProvider`, and call `FeatureFlags.refresh()` at startup.
3. Create the key in the vendor's console. See `docs/plugging-providers.md`.

## Flow 1: add a flag

1. Ask: what the flag controls, its type, the safe default (the behavior when the vendor is unreachable), and who creates the key in the vendor console (the developer does; you never write to the console).
2. Add it to `AppFlags` and to `AppFlags.all`:

```dart
static const FeatureFlag<bool> newCheckout = FeatureFlag(
  key: 'new_checkout',
  defaultValue: false,
);
static const List<FeatureFlag<Object>> all = [exampleFeature, newCheckout];
```

   Keys are `snake_case`, stable and unique. The default should be the old, safe behavior.
3. The catalog test fails when a key is empty or repeated: run it.
4. In the PR, name the flag and what it does, and say that the key must exist in the console.

## Flow 2: read a flag

Inject `FeatureFlags` and read it where the decision is made, normally the repository or use case, not the widget. Register the dependency in the screen's DI module with `getIt<FeatureFlags>()`.

```dart
final useNewCheckout = _flags.isEnabled(AppFlags.newCheckout);
```

Read it once per operation. Do not cache the value in a field that outlives the operation unless the behavior must not change mid-session.

## Flow 3: test

Use `InMemoryFlagsProvider` with a real `FeatureFlags`, not a mock. Cover the flag served as `true`, as `false`, and absent (the default):

```dart
final flags = FeatureFlags(provider: InMemoryFlagsProvider({'new_checkout': true}));
```

## Flow 4: remove a flag

1. Make the winning behavior the only one and delete the other branch.
2. Remove the flag from `AppFlags` and from `all`.
3. Tell the developer to delete the key in the console after the release that no longer reads it reaches users (older versions may still read it).

## Checklist

- [ ] Declared once in `AppFlags` and listed in `all`; key unique, default is the safe behavior.
- [ ] Read through `FeatureFlags`, never through a vendor SDK.
- [ ] Tests cover served, off and absent.
- [ ] PR names the flag; the developer creates the key in the console.
