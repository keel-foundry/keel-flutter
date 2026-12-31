# Module `feature_flags`

Vendor-independent feature flags. Depends only on `flutter`. It never imports a
vendor SDK.

## Must provide

- **`FeatureFlag<T>({key, defaultValue})`** with `T` of `bool`, `String` or `int`.
- **`FlagsProvider` contract**: `bool? boolValue(key)`, `String? stringValue(key)`,
  `int? intValue(key)` (synchronous, return `null` when there is no value or it has
  another type) and `Future<void> refresh()` (fetch and activate; must not throw).
- **Shipped implementations**: `NoOpFlagsProvider` (always `null`) and
  `InMemoryFlagsProvider([Map values])` with a `set(key, value)` method, for tests
  and local overrides.
- **`FeatureFlags({provider})`**: `isEnabled(FeatureFlag<bool>)`,
  `stringOf(FeatureFlag<String>)`, `intOf(FeatureFlag<int>)` and `refresh()`. Each
  read returns the provider value or the flag's default.
- **`AppFlags` catalog**: `abstract final class` with one `static const FeatureFlag`
  per flag and a `static const List<FeatureFlag<Object>> all`.

## Rules

- Flags are declared only in `AppFlags`. Keys are `snake_case`, stable and unique.
  The default is the old, safe behavior.
- A test guards the catalog: every key non-empty and unique.
- Features read flags only through `FeatureFlags`. The vendor implementation lives
  in the app and is registered in its `CoreAppModule`.
