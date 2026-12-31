# Plugging a vendor

Keel never depends on an analytics, logging or remote-config SDK. The core
modules define a contract (a provider interface). Your app implements it with
the SDK of your choice and registers it once. Features keep calling the same
code whichever vendor is behind it.

| Module | Contract | Shipped implementations |
| --- | --- | --- |
| `analytics` | `AnalyticsProvider.logEvent(name:, parameters:)` | `NoOpAnalyticsProvider`, `DebugPrintAnalyticsProvider` |
| `observability` | `ObservabilityProvider.log(level:, message:, attributes:, error:, stackTrace:)` | `NoOpObservabilityProvider`, `DebugPrintObservabilityProvider` |
| `feature_flags` | `FlagsProvider.boolValue / stringValue / intValue / refresh` | `NoOpFlagsProvider`, `InMemoryFlagsProvider` |

The only file that names a vendor is the app's `lib/core_app_module.dart`.

## Steps

1. Add the vendor SDK to the **app** package, not to a core module.
2. Create a class in the app that implements the contract.
3. Register it in `CoreAppModule` in place of the debug/no-op one.

Implementations must not throw. The scoped classes already guard calls, but a
provider that fails quietly is easier to live with.

## Example: Firebase Analytics

The code below is illustrative: check the SDK version you use.

```dart
// <app>/lib/vendors/firebase_analytics_provider.dart
import 'package:analytics/analytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

class FirebaseAnalyticsProvider implements AnalyticsProvider {
  const FirebaseAnalyticsProvider();

  @override
  void logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) {
    FirebaseAnalytics.instance.logEvent(name: name, parameters: parameters);
  }
}
```

```dart
// <app>/lib/core_app_module.dart
..registerLazySingleton<AnalyticsProvider>(() => const FirebaseAnalyticsProvider())
```

## Example: error reporting

```dart
class SentryObservabilityProvider implements ObservabilityProvider {
  const SentryObservabilityProvider();

  @override
  void log({
    required LogLevel level,
    required String message,
    required Map<String, Object> attributes,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level == LogLevel.error && error != null) {
      Sentry.captureException(error, stackTrace: stackTrace, hint: Hint.withMap(attributes));
    } else {
      Sentry.addBreadcrumb(Breadcrumb(message: message, data: attributes));
    }
  }
}
```

## Example: remote config flags

```dart
class FirebaseFlagsProvider implements FlagsProvider {
  FirebaseFlagsProvider(this._remoteConfig);

  final FirebaseRemoteConfig _remoteConfig;

  // Reads are synchronous: Remote Config serves the last activated values.
  // A key that was never set returns the SDK's default, so check the source.
  @override
  bool? boolValue(String key) => _has(key) ? _remoteConfig.getBool(key) : null;

  @override
  String? stringValue(String key) => _has(key) ? _remoteConfig.getString(key) : null;

  @override
  int? intValue(String key) => _has(key) ? _remoteConfig.getInt(key) : null;

  @override
  Future<void> refresh() async {
    try {
      await _remoteConfig.fetchAndActivate();
    } catch (_) {}
  }

  bool _has(String key) =>
      _remoteConfig.getValue(key).source != ValueSource.valueStatic;
}
```

Return `null` when the vendor has no value for the key: `FeatureFlags` then uses
the default declared in `AppFlags`.

## Choosing the provider per build

`CoreAppModule` is plain Dart, so pick by flavor or build mode:

```dart
..registerLazySingleton<AnalyticsProvider>(
  () => kReleaseMode
      ? const FirebaseAnalyticsProvider()
      : const DebugPrintAnalyticsProvider(),
)
```

## Testing

Features are tested with mocks of the scoped classes, and flag-dependent code with
`InMemoryFlagsProvider`. Neither needs a vendor. Test your provider
implementations in the app, mocking the SDK.
